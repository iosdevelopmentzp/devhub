import SwiftUI
import DevHubDomain
import DevHubUI

struct MockServerBar: View {
    @Environment(NetworkStore.self) private var network
    @Environment(MockServerStore.self) private var mockServer
    @Environment(MockSetsStore.self) private var mockSets
    @Environment(IdentityStore.self) private var identityStore
    @Environment(SimulatorsStore.self) private var simulators

    let showsMockControls: Bool

    var body: some View {
        let model = model
        return VStack(alignment: .leading, spacing: Space.s) {
            FlowLayout(spacing: Space.s, lineSpacing: Space.s) {
                devicePicker
                if showsMockControls {
                    mockControls(model)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if showsMockControls {
                stateLines(model)
            }
        }
        .controlSize(.small)
        .padding(Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CardBackground())
        .padding(.horizontal, Space.gutter)
        .padding(.top, Space.s)
        .background(Theme.base)
    }

    private var devicePicker: some View {
        let options = MockServerBarMapper.deviceOptions(simulators: simulators.all, runtime: simulators.runtime(for:))
        return Picker("Simulator", selection: Binding(get: { network.selectedUDID }, set: { network.select($0) })) {
            Text("Choose a booted simulator").tag(Simulator.ID?.none)
            ForEach(options) { option in
                Text(option.title).tag(Simulator.ID?.some(option.id))
            }
        }
        .labelsHidden()
        .fixedSize()
        .hint("Only booted simulators are listed")
    }

    @ViewBuilder
    private func mockControls(_ model: MockServerBarModel) -> some View {
        @Bindable var mockSets = mockSets
        SegmentedTabs(
            selection: modeBinding,
            items: model.modes.map { SegmentedTabItem(id: $0.id, title: $0.title) },
            style: .track
        )
        .fixedSize()
        .disabled(network.selectedUDID == nil)
        .hint("Off: the app talks to its real hosts. Passthrough: DevHub forwards every request and shows it with exact timing. Mock: rules from the set answer first, the rest is forwarded.")
        if model.showsSetPicker {
            Picker("Mock set", selection: setBinding) {
                Text("Choose a set").tag(MockSet.ID?.none)
                ForEach(model.sets) { option in
                    Text(option.title).tag(MockSet.ID?.some(option.id))
                }
            }
            .labelsHidden()
            .fixedSize()
            .hint("The rules of this set answer matching requests")
        }
        Toggle(isOn: $mockSets.isShowingRules) {
            Label("Rules", systemImage: "list.bullet.rectangle")
        }
        .toggleStyle(.button)
        .fixedSize()
        .hint("Edit mock sets and their rules")
    }

    @ViewBuilder
    private func stateLines(_ model: MockServerBarModel) -> some View {
        HStack(spacing: Space.xs + 2) {
            StatusDot(color: model.statusTint.color)
            Text(model.statusText)
                .font(Typo.mono)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .hint(model.statusHint)
            Image(systemName: "info.circle")
                .font(Typo.meta)
                .foregroundStyle(.secondary)
                .hint(MockServerBarModel.limitsHint)
            Spacer(minLength: Space.s)
            applyButton(model)
        }
        if let appText = model.appText {
            HStack(spacing: Space.xs + 2) {
                StatusDot(color: model.appTint.color)
                Text(appText)
                    .font(Typo.meta)
                    .foregroundStyle(model.appTint == .orange ? Tint.orange.color : .secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .hint(model.appHint)
                Spacer(minLength: 0)
            }
        }
        if let error = model.error {
            Text(error)
                .font(Typo.meta)
                .foregroundStyle(Tint.red.color)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private func applyButton(_ model: MockServerBarModel) -> some View {
        let button = Button(model.applyTitle, systemImage: "arrow.clockwise") {
            guard let udid = network.selectedUDID else { return }
            mockServer.apply(on: udid)
        }
        .fixedSize()
        .disabled(model.canApply == false)
        .hint("Stop the app and launch it again with the chosen network mode. The app reads the server address only at launch.")
        if model.isApplyProminent {
            button.buttonStyle(AccentButtonStyle())
        } else {
            button
        }
    }

    private var modeBinding: Binding<MockMode> {
        Binding(
            get: { network.selectedUDID.map { mockServer.settings(for: $0).mode } ?? .off },
            set: { mode in
                guard let udid = network.selectedUDID else { return }
                mockServer.setMode(mode, for: udid)
            }
        )
    }

    private var setBinding: Binding<MockSet.ID?> {
        Binding(
            get: { network.selectedUDID.flatMap { mockServer.settings(for: $0).setID } },
            set: { setID in
                guard let udid = network.selectedUDID else { return }
                mockServer.selectSet(setID, for: udid)
            }
        )
    }

    private var model: MockServerBarModel {
        let udid = network.selectedUDID
        return MockServerBarMapper.model(
            settings: udid.map { mockServer.settings(for: $0) } ?? .off,
            state: udid.flatMap { mockServer.states[$0] },
            sets: mockSets.sets,
            hasSimulator: udid != nil,
            isApplying: udid.map(mockServer.isApplying) ?? false,
            needsApply: udid.map(mockServer.needsApply) ?? false,
            error: udid.flatMap { mockServer.errors[$0] },
            app: udid.flatMap { identityStore.installedApp(for: $0) },
            report: udid.flatMap { identityStore.reports[$0] },
            lastLaunch: udid.flatMap { identityStore.settings(for: $0).lastLaunch },
            profiles: identityStore.profiles
        )
    }
}

#Preview {
    MockServerBar(showsMockControls: true)
        .previewEnvironment()
        .frame(width: 720)
}
