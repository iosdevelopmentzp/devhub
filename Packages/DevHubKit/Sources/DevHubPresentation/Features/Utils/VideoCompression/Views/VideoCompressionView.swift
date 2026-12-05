import SwiftUI
import DevHubDomain
import DevHubUI

struct VideoCompressionView: View {
    @Environment(ProjectSession.self) private var session
    @Environment(VideoCompressionStore.self) private var video
    @Environment(AppActions.self) private var appActions
    @Environment(\.panelOpenCount) private var openCount

    @State private var isDropTargeted = false

    var body: some View {
        @Bindable var video = video
        let engine = engine
        VStack(spacing: 0) {
            VideoSettingsBar(settings: $video.settings, engine: engine)
            Divider()
            if engine.showsChip == false {
                VideoEngineCard(
                    model: engine,
                    onInstall: video.installEngine,
                    onGetHomebrew: { appActions.open(VideoCompressionText.homebrewPage) },
                    onCheckAgain: { Task { await video.checkEngine() } }
                )
                .padding(.horizontal, Space.gutter)
                .padding(.top, Space.m)
            }
            Text(VideoCompressionText.description(for: video.settings.quality))
                .font(Typo.meta)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Space.gutter)
                .padding(.top, Space.m)
            VideoDropZone(isTargeted: isDropTargeted, isCompact: video.jobs.isEmpty == false, onChoose: chooseVideos)
                .padding(.horizontal, Space.gutter)
                .padding(.vertical, Space.m)
            if video.jobs.isEmpty == false {
                Divider()
                listToolbar
                Divider()
                jobList
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Theme.surface)
        .animation(Motion.fold, value: video.jobs.isEmpty)
        .dropDestination(for: URL.self) { urls, _ in
            video.add(paths: urls.filter(\.isFileURL).map(\.path))
            return true
        } isTargeted: { isTargeted in
            isDropTargeted = isTargeted
        }
        .task(id: openCount) {
            await video.checkEngine()
        }
    }

    private var engine: VideoEngineModel {
        VideoEngineMapper.model(for: video.engine, install: video.install, isChecking: video.isCheckingEngine)
    }

    private var rows: [VideoJobRowModel] {
        video.jobs.filter { session.matchesSearch($0.name) }.map { VideoJobRowMapper.model(for: $0, isEngineReady: video.isEngineReady) }
    }

    private var listToolbar: some View {
        ScreenToolbar {
            Text("Videos")
                .font(Typo.label.weight(.semibold))
                .foregroundStyle(.secondary)
                .fixedSize()
            CountBadge(video.jobs.count)
        } trailing: {
            TabSearchField()
            if video.hasFinishedJobs {
                Button("Clear Finished") {
                    video.clearFinished()
                }
                .fixedSize()
                .hint("Removes the finished, failed and stopped rows. The files stay.")
            }
        }
    }

    private var jobList: some View {
        let rows = rows
        return ListState(failure: nil, isLoading: false, loadingTitle: "", empty: nil, noResultsFor: rows.isEmpty ? session.searchText : nil) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(rows) { model in
                        VideoJobRow(
                            model: model,
                            onStop: { video.stop(model.id) },
                            onRemove: { video.remove(model.id) },
                            onCompressAgain: { video.compressAgain(model.id) },
                            onReveal: { appActions.revealInFinder(path: $0) },
                            onOpen: { appActions.openWithDefaultApp(path: $0) }
                        )
                        Divider()
                            .padding(.leading, 56)
                    }
                }
                .padding(.bottom, Space.s)
            }
        }
    }

    private func chooseVideos() {
        let urls = FolderPicker.chooseFiles(
            directory: ProjectPath("~/Desktop").url,
            prompt: "Compress",
            message: "Choose one or more videos. Each result goes next to its original.",
            extensions: VideoCompressionPolicy.videoExtensions.sorted()
        )
        video.add(paths: urls.map(\.path))
    }
}

#Preview {
    VideoCompressionView()
        .previewEnvironment()
}
