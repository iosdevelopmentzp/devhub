import Foundation
import DevHubDomain

enum DevEnvironmentFilterMapper {

    static func sections(_ sections: [DevEnvironmentToolSectionModel]?, query: String) -> [DevEnvironmentToolSectionModel]? {
        guard let sections, isFiltering(query) else { return sections }
        return sections.compactMap { section in
            var filtered = section
            filtered.rows = section.rows.filter { matches($0.searchText, query: query) }
            return filtered.rows.isEmpty ? nil : filtered
        }
    }

    static func pathRows(_ rows: [DevEnvironmentPathRowModel]?, query: String) -> [DevEnvironmentPathRowModel]? {
        guard let rows, isFiltering(query) else { return rows }
        return rows.filter { matches($0.searchText, query: query) }
    }

    static func matches(_ package: DevEnvironmentPackageRowModel, query: String) -> Bool {
        isFiltering(query) == false || matches(package.searchText, query: query)
    }

    static func isFiltering(_ query: String) -> Bool {
        query.trimmingCharacters(in: .whitespaces).isEmpty == false
    }

    private static func matches(_ text: String, query: String) -> Bool {
        text.localizedCaseInsensitiveContains(query.trimmingCharacters(in: .whitespaces))
    }
}
