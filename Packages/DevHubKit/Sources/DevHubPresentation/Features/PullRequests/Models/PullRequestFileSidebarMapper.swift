import Foundation
import DevHubUI

enum PullRequestFileSidebarMapper {

    static func model(for loaded: PullRequestDetailsModel.Loaded) -> PullRequestFileSidebarModel {
        let files = loaded.files
        let viewed = files.filter(\.isViewed).count
        return PullRequestFileSidebarModel(
            title: "Files \(files.count)",
            progressText: "\(viewed) of \(files.count) viewed",
            progress: files.isEmpty ? 0 : Double(viewed) / Double(files.count),
            groups: loaded.fileGroups,
            rows: files.map(row),
            emptyText: files.isEmpty ? "No files" : nil
        )
    }

    static func filtered(_ model: PullRequestFileSidebarModel, query: String) -> PullRequestFileSidebarModel {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard needle.isEmpty == false, model.rows.isEmpty == false else { return model }
        var filtered = model
        filtered.rows = model.rows.filter { $0.path.localizedCaseInsensitiveContains(needle) }
        filtered.emptyText = filtered.rows.isEmpty ? "No file matches “\(needle)”" : nil
        return filtered
    }

    static func row(_ file: PullRequestFileRowModel) -> PullRequestFileSidebarRowModel {
        PullRequestFileSidebarRowModel(
            id: file.id,
            letter: file.letter,
            letterTint: file.letterTint,
            fileName: file.fileName,
            folder: file.detail,
            path: file.path,
            additionsText: file.additionsText,
            deletionsText: file.deletionsText,
            isViewed: file.isViewed,
            isExpanded: file.isExpanded,
            isChanged: file.reviewTag != nil,
            threadCountText: file.threadCountText,
            hint: "\(file.path). Click to show its diff."
        )
    }
}
