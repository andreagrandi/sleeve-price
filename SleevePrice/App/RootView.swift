import SleevePriceKit
import SwiftUI

/// The root of the app: a navigation stack on the camera with a sheet for text search.
struct RootView: View {
    private let loader: ResultModel.Loader
    private let coverReader: any CoverReader
    private let search: ConfirmSearchModel.Search
    @Environment(SettingsStore.self) private var settings
    @State private var router: AppRouter
    /// One model for the app's lifetime, so the sheet reopens with the last typed values.
    @State private var searchModel: SearchByTextModel
    @State private var cameraModel: CameraModel

    init(discogsClient: DiscogsClient) {
        loader = .live(client: discogsClient)
        coverReader = Self.makeCoverReader()
        search = { query throws(DiscogsError) in try await discogsClient.search(query) }
        let router = AppRouter()
        #if DEBUG
        // Starts on the result for a master, for screenshots and UI tests: -openResult 24212
        let arguments = ProcessInfo.processInfo.arguments
        if let flag = arguments.firstIndex(of: "-openResult"),
           arguments.indices.contains(flag + 1),
           let masterID = Int(arguments[flag + 1]) {
            router.push(.result(.master(id: masterID)))
        }
        #endif
        _router = State(initialValue: router)
        _cameraModel = State(initialValue: CameraModel.live { image in
            router.push(.readingCover(CapturedPhoto(image: image)))
        })
        _searchModel = State(initialValue: SearchByTextModel(
            recents: RecentSearchesStore(),
            search: { query throws(DiscogsError) in try await discogsClient.search(query) }
        ))
    }

    var body: some View {
        NavigationStack(path: $router.path) {
            CameraView(model: cameraModel)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Route.self) { route in
                    destination(for: route)
                        .toolbar(.hidden, for: .navigationBar)
                }
        }
        .sheet(item: $router.sheet) { sheet in
            switch sheet {
            case .searchByText:
                SearchByTextView(model: searchModel)
            }
        }
        .environment(router)
    }

    private static func makeCoverReader() -> any CoverReader {
        #if DEBUG
        if let fake = FakeCoverReader.fromLaunchArguments { return fake }
        #endif
        return VisionCoverReader()
    }

    private func readingCover(_ photo: CapturedPhoto) -> some View {
        ReadingCoverView(
            model: ReadingCoverModel(
                photo: photo,
                reader: coverReader,
                search: search,
                onOutcome: { [router] outcome in
                    switch outcome {
                    case .confirm(let words, let barcode):
                        router.replaceTop(with: .confirmSearch(.init(words: words, barcode: barcode, photo: photo)))
                    case .couldNotRead: router.replaceTop(with: .couldNotRead)
                    case .result(let source): router.replaceTop(with: .result(source))
                    case .pickAlbum(let results, let code): router.replaceTop(with: .pickAlbum(results, code: code))
                    }
                },
                onCancel: { [router] in router.pop() }
            )
        )
    }

    @ViewBuilder
    private func destination(for route: Route) -> some View {
        switch route {
        case .confirmSearch(let input): ConfirmSearchView(model: ConfirmSearchModel(input: input, search: search))
        case .readingCover(let photo): readingCover(photo)
        case .pickAlbum(let results, let code): PickAlbumView(results: results, code: code)
        case .result(let source): ResultView(source: source, loader: loader, settings: settings)
        case .settings: SettingsView()
        case .settingsChoice(let choice): SettingsChoiceView(choice: choice)
        case .couldNotRead: CouldNotReadView()
        case .about: AboutView()
        case .discogsAttribution: DiscogsAttributionView()
        }
    }
}

#if DEBUG
private let previewClient = DiscogsClient(credentials: DiscogsCredentials(key: "preview", secret: "preview"))

#Preview("Light") {
    RootView(discogsClient: previewClient)
        .environment(SettingsStore(defaults: UserDefaults(suiteName: "preview")!))
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    RootView(discogsClient: previewClient)
        .environment(SettingsStore(defaults: UserDefaults(suiteName: "preview")!))
        .preferredColorScheme(.dark)
}
#endif
