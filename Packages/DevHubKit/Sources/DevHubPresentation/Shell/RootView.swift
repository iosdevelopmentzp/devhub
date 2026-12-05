import SwiftUI
import DevHubDomain
import DevHubUI

struct RootView: View {
    @Environment(Navigator.self) private var navigator
    @Environment(ProjectSession.self) private var session
    @Environment(Toaster.self) private var toaster
    @Environment(OutputPanelState.self) private var output
    @Environment(UsageStore.self) private var usage
    @Environment(SimulatorsStore.self) private var simulators
    @Environment(BuildStore.self) private var build
    @Environment(WorktreesStore.self) private var worktrees
    @Environment(ConfigStore.self) private var config
    @Environment(\.hintCenter) private var hintCenter
    @Environment(\.isPinnedWindow) private var isPinnedWindow
    @Environment(WindowLayout.self) private var layout

    @State private var paletteRecents = PaletteRecents()

    private static let paletteTop = Space.xl * 2

    var body: some View {
        @Bindable var navigator = navigator
        VStack(spacing: 0) {
            HeaderView()
            Divider()
            FeatureTabBar(selection: $navigator.selection)
            Divider()
            if session.hasProject {
                featureView
                OperationsStrip(origin: nil)
            } else {
                NoProjectState()
            }
            if output.isVisible {
                OutputPanel()
            }
            Divider()
            FooterView()
        }
        .overlay(alignment: .top) {
            paletteOverlay
        }
        .overlay {
            if let hintCenter {
                HintOverlay(center: hintCenter)
            }
        }
        .modifier(WindowFrame(layout: layout, isPinnedWindow: isPinnedWindow))
        .background(Theme.base)
        .clipShape(RoundedRectangle(cornerRadius: isPinnedWindow ? 0 : 10, style: .continuous))
        .background(WindowAppearance(name: .aqua))
        .colorScheme(.light)
        .task(id: layout.openCount) {
            usage.startPolling()
            async let usageRefresh: Void = usage.refreshIfStale()
            async let simulatorsRefresh: Void = simulators.refresh()
            guard session.hasProject else {
                _ = await (usageRefresh, simulatorsRefresh)
                return
            }
            async let schemesRefresh: Void = build.refreshSchemes()
            async let worktreesRefresh: Void = worktrees.refresh()
            async let configRefresh: Void = config.reload()
            _ = await (usageRefresh, simulatorsRefresh, schemesRefresh, worktreesRefresh, configRefresh)
        }
    }

    @ViewBuilder
    private var selectedView: some View {
        switch navigator.selection {
        case .feature(let id):
            FeatureRegistry.feature(id).makeView()
        case .utility(let id):
            UtilityTabView(id: id)
        case .custom(let id):
            if let tab = config.resolved.tabs.first(where: { $0.id == id }) {
                CustomTabView(tab: tab)
            } else {
                FeatureRegistry.feature(FeatureRegistry.defaultFeatureID).makeView()
            }
        }
    }

    private var featureView: some View {
        ZStack {
            selectedView
                .id(navigator.currentTab)
                .transition(.asymmetric(insertion: .opacity, removal: .identity))
        }
        .animation(Motion.fast, value: navigator.selection)
        .environment(\.panelOpenCount, layout.openCount)
        .onChange(of: navigator.currentTab) { old, new in
            session.switchSearch(from: old, to: new)
        }
        .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)
        .clipped()
        .overlay(alignment: .bottom) {
            VStack(spacing: 0) {
                OperationsTray(origin: nil, maxHeight: layout.size.height * 0.45)
                if let toast = toaster.text {
                    ToastView(text: toast)
                        .padding(.bottom, Space.m)
                }
            }
            .animation(Motion.standard, value: toaster.text)
        }
    }

    private var paletteOverlay: some View {
        ZStack(alignment: .top) {
            if navigator.isPaletteOpen, session.hasProject {
                Color.black.opacity(0.12)
                    .onTapGesture { navigator.isPaletteOpen = false }
                    .transition(.opacity)
                CommandPalette(recents: $paletteRecents, onClose: { navigator.isPaletteOpen = false })
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    .shadow(color: Theme.shadow, radius: Space.m, y: Space.xs)
                    .padding(.top, Self.paletteTop)
                    .transition(.scale(scale: 0.97, anchor: .top).combined(with: .opacity))
            }
        }
        .animation(Motion.fast, value: navigator.isPaletteOpen)
    }
}

#Preview {
    RootView()
        .previewEnvironment()
}
