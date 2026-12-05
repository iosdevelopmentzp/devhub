import Foundation

package struct StartAISessionUseCase: Sendable {
    package let folders: any AISessionFolderRepository
    package let opener: any WorkspaceOpening

    private struct Prepared {
        let command: String
        let record: AILaunchRecord
        let attachmentCount: Int
        let unknownPlaceholders: [String]
    }

    @concurrent
    package func execute(
        _ plan: AILaunchPlan,
        checkout: @escaping @Sendable () async throws -> String,
        onStep: @escaping @Sendable (AILaunchStep) async -> Void
    ) async throws -> AILaunchResult {
        await onStep(.checkout)
        let path = try await resolve(checkout)
        try Task.checkCancellation()
        await onStep(.writing)
        let folder: String
        do {
            folder = try await folders.create(projectFolder: AISessionFolderPolicy.projectFolderName(plan.projectPath), name: plan.folderName)
        } catch {
            throw AILaunchError.prepare(error.localizedDescription)
        }
        do {
            let prepared = try await prepare(plan, folder: folder, checkoutPath: path)
            try Task.checkCancellation()
            await onStep(.opening)
            if let failure = await opener.runInTerminal(plan.terminalApp, at: path, command: prepared.command) {
                throw AILaunchError.terminal(app: plan.terminalApp, message: failure)
            }
            return AILaunchResult(record: prepared.record, attachmentCount: prepared.attachmentCount, unknownPlaceholders: prepared.unknownPlaceholders)
        } catch {
            await folders.remove([folder])
            if error is CancellationError || error is AILaunchError {
                throw error
            }
            throw AILaunchError.prepare(error.localizedDescription)
        }
    }

    @concurrent
    package func prompt(for plan: AILaunchPlan) async -> AILaunchPrompt {
        let written = AIAttachmentPolicy.plan(plan.attachments).map { AIAttachmentWritten(plan: $0, path: nil, bytes: nil) }
        return render(plan, written: written, values: plan.request.values)
    }

    private func resolve(_ checkout: @Sendable () async throws -> String) async throws -> String {
        do {
            return try await checkout()
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as AILaunchError {
            throw error
        } catch {
            throw AILaunchError.checkout(error.localizedDescription)
        }
    }

    private func prepare(_ plan: AILaunchPlan, folder: String, checkoutPath: String) async throws -> Prepared {
        var written: [AIAttachmentWritten] = []
        for item in AIAttachmentPolicy.plan(plan.attachments) {
            try Task.checkCancellation()
            let name = item.attachment.fileName
            switch item.delivery {
            case let .textFile(lines, _):
                let bytes = try await folders.write(lines: lines, named: name, in: folder)
                written.append(AIAttachmentWritten(plan: item, path: folder + "/" + name, bytes: bytes))
            case let .copy(source, limit):
                if let bytes = try await folders.copy(source, named: name, in: folder, redacting: item.attachment.kind.redactsText, byteLimit: limit) {
                    written.append(AIAttachmentWritten(plan: item, path: folder + "/" + name, bytes: bytes))
                } else {
                    let fallback = AIAttachmentPlan(attachment: item.attachment, delivery: AIAttachmentPolicy.oversized(item.attachment, path: source))
                    written.append(AIAttachmentWritten(plan: fallback, path: nil, bytes: nil))
                }
            case .inPrompt, .link, .skipped:
                written.append(AIAttachmentWritten(plan: item, path: nil, bytes: nil))
            }
        }
        var values = plan.request.values
        values["session_dir"] = folder
        values["checkout_path"] = values["checkout_path"] ?? checkoutPath
        if let log = written.first(where: { [.buildLog, .jobLog, .appLog].contains($0.plan.attachment.kind) && $0.path != nil })?.path {
            values["log"] = log
        }
        let prompt = render(plan, written: written, values: values)
        let hasPrompt = prompt.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
        let promptPath = folder + "/prompt.md"
        if hasPrompt {
            _ = try await folders.write(prompt.text, named: "prompt.md", in: folder)
        }
        let passesFlags = plan.passesFlags || hasPrompt == false
        let flags = passesFlags ? AILaunchCommandPolicy.flags(for: plan.tool, sessionName: plan.sessionName, sessionID: plan.sessionID, folder: folder, remoteControl: plan.remoteControl) : []
        let record = AILaunchRecord(
            id: plan.folderName,
            projectPath: plan.projectPath,
            touchpoint: plan.request.touchpoint,
            problemKey: plan.request.problemKey,
            tool: plan.tool,
            checkoutPath: checkoutPath,
            sessionID: plan.tool == .claude && passesFlags ? plan.sessionID : nil,
            sessionName: plan.sessionName,
            startedAt: plan.startedAt,
            folder: folder
        )
        _ = try await folders.write(manifest(record, written: written), named: "launch.json", in: folder)
        return Prepared(
            command: hasPrompt ? AILaunchCommandPolicy.command(template: plan.commandTemplate, promptPath: promptPath, flags: flags) : AILaunchCommandPolicy.promptlessCommand(tool: plan.tool, flags: flags),
            record: record,
            attachmentCount: written.filter { $0.plan.delivery.isSent }.count,
            unknownPlaceholders: prompt.unknownPlaceholders
        )
    }

    private func render(_ plan: AILaunchPlan, written: [AIAttachmentWritten], values: [String: String]) -> AILaunchPrompt {
        let facts = AILaunchFactsPolicy.render(plan.request.facts, omitting: plan.omittedFacts)
        return AILaunchPromptPolicy.prompt(facts: facts, instruction: plan.instruction, attachments: AILaunchPromptPolicy.attachmentList(written), context: plan.context, values: values)
    }

    private func manifest(_ record: AILaunchRecord, written: [AIAttachmentWritten]) -> String {
        let items = written.compactMap { item -> AILaunchManifest.Item? in
            let attachment = item.plan.attachment
            switch item.plan.delivery {
            case .inPrompt: return AILaunchManifest.Item(name: attachment.title, kind: attachment.kind, how: "prompt", source: nil)
            case .textFile: return AILaunchManifest.Item(name: attachment.fileName, kind: attachment.kind, how: "file", source: nil)
            case let .copy(source, _): return AILaunchManifest.Item(name: attachment.fileName, kind: attachment.kind, how: "copy", source: source)
            case let .link(address): return AILaunchManifest.Item(name: attachment.title, kind: attachment.kind, how: "link", source: address)
            case .skipped: return nil
            }
        }
        let value = AILaunchManifest(touchpoint: record.touchpoint, tool: record.tool, checkout: record.checkoutPath, sessionName: record.sessionName, sessionID: record.sessionID, startedAt: record.startedAt, attachments: items)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        let data = (try? encoder.encode(value)) ?? Data()
        return String(decoding: data, as: UTF8.self) + "\n"
    }
}
