import Foundation

struct ProjectDependencyFact: Identifiable, Equatable {
    var id: String {
        label
    }

    var label: String
    var value: String
    var isMono: Bool
}
