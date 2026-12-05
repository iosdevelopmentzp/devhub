import Foundation

enum PullRequestStatusCell<Value: Equatable>: Equatable {
    case loaded(Value)
    case loading(hint: String)
    case failed(reason: String)

    var value: Value? {
        guard case .loaded(let value) = self else { return nil }
        return value
    }
}
