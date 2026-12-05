import SwiftUI
import DevHubDomain
import DevHubUI

struct DoctorSection: View {
    @Environment(DoctorStore.self) private var doctor
    @Environment(Notifier.self) private var notifier
    @Environment(CIDiagnosticsStore.self) private var ciDiagnostics
    @Environment(CIBranchRunsStore.self) private var ciRuns
    @Environment(SupportBundleStore.self) private var supportBundle
    @Environment(AppActions.self) private var appActions

    var body: some View {
        SettingsSection("Doctor", footer: "DevHub looks for each tool in /opt/homebrew/bin, /usr/local/bin, ~/.local/bin and its own PATH. A tool that a project does not use can stay missing.") {
            HStack(spacing: Space.s) {
                if doctor.isChecking {
                    ProgressView()
                        .controlSize(.small)
                }
                Button("CI Diagnostics…") {
                    Task { await ciDiagnostics.save(CIDiagnosticsSnapshot(branchRun: ciRuns.run, branchWorkflows: ciRuns.workflows, baseRun: ciRuns.baseRun, baseWorkflows: ciRuns.baseWorkflows)) }
                }
                .disabled(ciDiagnostics.isBusy)
                .hint(PullRequestDetailsMapper.ciDiagnosticsHint)
                Button("Check Again") {
                    Task { await doctor.check() }
                }
                .disabled(doctor.isChecking)
            }
            .controlSize(.small)
            .fixedSize()
        } content: {
            ForEach(doctor.statuses, id: \.tool.name) { status in
                DoctorRow(model: DoctorRowMapper.model(for: status)) {}
            }
            if let access = doctor.codeHostAccess {
                DoctorRow(model: DoctorRowMapper.codeHostAccess(access)) {}
            }
            DoctorRow(model: DoctorRowMapper.accessibility(isTrusted: doctor.isAccessibilityTrusted)) {
                if doctor.isAccessibilityTrusted == false {
                    Button("Open System Settings") {
                        doctor.requestAccessibility()
                    }
                    .controlSize(.small)
                    .fixedSize()
                }
            }
            DoctorRow(model: DoctorRowMapper.notifications(notifier.permission)) {}
            SettingsRow("Development setup", detail: "Utils → Environment shows the tools, PATH, Homebrew and shell files of this Mac, and what to fix there.") {
                Button("Open Environment") {
                    appActions.openUtility(.environment)
                }
                .controlSize(.small)
                .fixedSize()
            }
            SettingsRow(
                "Support bundle",
                detail: "One text for a bug report: the version, settings, tools, config problems, the last 100 commands, Recent and the last crash of DevHub. Links, e-mails, IP addresses, tokens, your user name, paths, project, scheme and bundle names, branches and logins are replaced."
            ) {
                HStack(spacing: Space.s) {
                    Button("Copy") {
                        Task { await supportBundle.copy() }
                    }
                    Button("Save…") {
                        Task { await supportBundle.save() }
                    }
                }
                .controlSize(.small)
                .fixedSize()
                .disabled(supportBundle.isBusy)
            }
        }
        .task {
            await doctor.check()
            await notifier.refreshPermission()
        }
    }
}

#Preview {
    ScrollView {
        DoctorSection()
            .padding()
    }
    .previewEnvironment()
}
