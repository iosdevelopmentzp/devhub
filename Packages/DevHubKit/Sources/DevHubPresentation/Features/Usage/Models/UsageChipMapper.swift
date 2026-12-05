import Foundation
import DevHubDomain
import DevHubUI

enum UsageChipMapper {
    static let detailsHint = "Click for the details of today."

    static func model(for providers: [UsageProviderModel], isRefreshing: Bool, isShown: Bool) -> UsageChipModel? {
        guard isShown, providers.isEmpty == false else { return nil }
        let meters = providers.flatMap { $0.summary?.meters ?? [] }
        let errors = providers.compactMap(\.error)
        guard let fullest = meters.max(by: { $0.fraction < $1.fraction }) else {
            return emptyModel(errors: errors, isRefreshing: isRefreshing)
        }
        return UsageChipModel(
            text: meters.map(\.percentText).joined(separator: " · "),
            fraction: fullest.fraction,
            barTint: fullest.levelTint,
            showsWarning: errors.isEmpty == false,
            hint: [providerSentence(providers), "The bar shows the fullest limit, \(fullest.title).", detailsHint].joined(separator: " ")
        )
    }

    private static func emptyModel(errors: [String], isRefreshing: Bool) -> UsageChipModel {
        guard isRefreshing == false, errors.isEmpty == false else {
            return UsageChipModel(text: "Usage…", fraction: nil, barTint: nil, showsWarning: false, hint: "Reading the usage limits. \(detailsHint)")
        }
        return UsageChipModel(
            text: "Usage",
            fraction: nil,
            barTint: nil,
            showsWarning: true,
            hint: "Cannot read the usage: \(errors.joined(separator: " ")) \(detailsHint)"
        )
    }

    private static func providerSentence(_ providers: [UsageProviderModel]) -> String {
        providers.map { provider in
            guard let summary = provider.summary else {
                return "\(provider.title): \(provider.error ?? provider.loadingText)."
            }
            let limits = summary.meters.map { "\($0.title) \($0.percentText)" }.joined(separator: ", ")
            return "\(provider.title): \(limits.isEmpty ? summary.note ?? "no limits" : limits)."
        }
        .joined(separator: " ")
    }
}
