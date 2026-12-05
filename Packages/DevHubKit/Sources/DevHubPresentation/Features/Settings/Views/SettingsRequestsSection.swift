import SwiftUI
import DevHubDomain
import DevHubUI

struct SettingsRequestsSection: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(PullRequestReviewMemory.self) private var reviews
    @Environment(FlakyTestLedger.self) private var flakyTests
    @Environment(Toaster.self) private var toaster
    @Environment(\.codeHostWords) private var words

    var body: some View {
        @Bindable var settings = settings
        SettingsSection(words.requestsTitle, footer: nil) {
            SettingsToggleRow("Show the number of \(words.requests) waiting for your review in the menu bar", detail: nil, isOn: $settings.values.showReviewCountInMenuBar)
                .hint("Open \(words.requests) by other people, not drafts, that you have not approved. Checked every 5 minutes.")
            SettingsToggleRow("Show the CI state of my \(words.requests) on the menu bar icon", detail: nil, isOn: $settings.values.showCIStateInMenuBar)
                .hint("A red dot while the \(words.checks) of one of your open \(words.requests) failed, an orange dot while a CircleCI job of it waits for an approval. The hint of the icon names the \(words.request).")
            SettingsToggleRow("Remember what I reviewed", detail: nil, isOn: remembersReviews)
                .hint("When you approve, comment, ask for changes or mark every file as viewed, DevHub saves the diff of each file on this Mac. The details then show the files that changed since, and Viewed marks stay until a file changes. Off removes everything DevHub saved.")
            SettingsRow(
                FlakyLedgerText.title(count: flakyTests.records.count),
                detail: "A test that failed in a CircleCI workflow and passed when the same commit ran again. DevHub counts it per project and marks it \"flaky (DevHub)\" next to the CircleCI Insights list."
            ) {
                Button("Forget Flaky Tests") {
                    flakyTests.forget()
                    toaster.show("Flaky tests forgotten")
                }
                .controlSize(.small)
                .fixedSize()
                .disabled(flakyTests.records.isEmpty)
            }
        }
    }

    private var remembersReviews: Binding<Bool> {
        Binding(
            get: { settings.values.remembersReviews },
            set: { isOn in
                settings.values.remembersReviews = isOn
                guard isOn == false else { return }
                reviews.forgetAll()
            }
        )
    }
}

#Preview {
    SettingsRequestsSection()
        .padding()
        .previewEnvironment()
}
