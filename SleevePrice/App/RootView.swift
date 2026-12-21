import SleevePriceKit
import SwiftUI

/// The root of the app: a navigation stack on the camera with a sheet for text search.
struct RootView: View {
    private let loader: ResultModel.Loader
    private let coverReader: any CoverReader
    private let search: ConfirmSearchModel.Search
    @Environment(SettingsStore.self) private var settings
    @Environment(AccountStore.self) private var account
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
            router.push(.result(.master(id: masterID, album: nil)))
        }
        // The other screens the screenshot script opens: -openSettings and -openConfirmSearch.
        let process = ProcessInfo.processInfo
        if process.hasFlag("-openSettings") {
            router.push(.settings)
        }
        if process.hasFlag("-openConfirmSearch") {
            router.push(.confirmSearch(Self.screenshotConfirmInput()))
        }
        // Pair with -FakeRecognizer slow, so the reading screen stays up for the screenshot.
        if process.hasFlag("-openReadingCover"), let photo = Self.screenshotCameraPhoto() {
            router.push(.readingCover(photo))
        }
        #endif
        _router = State(initialValue: router)
        _cameraModel = State(initialValue: CameraModel.live { photo in
            router.push(.readingCover(photo))
        })
        let searchModel = SearchByTextModel(
            recents: RecentSearchesStore(),
            search: { query throws(DiscogsError) in try await discogsClient.search(query) }
        )
        #if DEBUG
        // Opens the search sheet with the fictional album typed in, so no real placeholder text shows.
        if process.hasFlag("-openSearchByText") {
            searchModel.artist = "The Velvet Hours"
            searchModel.title = "Low Tide Radio"
            // Filled too, because the empty field's placeholder shows a real catalogue number.
            searchModel.code = "HLP 1042"
            router.present(.searchByText)
        }
        #endif
        _searchModel = State(initialValue: searchModel)
    }

    /// Text grows up to the largest standard size. The accessibility sizes above it break the settings rows,
    /// the screen titles and the result layout, so they render at this size. A sheet does not inherit it.
    private static let textSizes = ...DynamicTypeSize.xxxLarge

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
                    .dynamicTypeSize(Self.textSizes)
            }
        }
        .environment(router)
        .dynamicTypeSize(Self.textSizes)
        .task { await account.watchForRejectedTokens() }
        #if DEBUG
        .task { await openPickAlbumIfRequested() }
        #endif
    }

    #if DEBUG
    /// The Confirm search input for the fictional album, with its bundled cover as the captured photo.
    private static func screenshotConfirmInput() -> ConfirmSearchInput {
        ConfirmSearchInput(
            words: SearchWordCleaner.words(from: FakeCoverReader.screenshotLines),
            barcode: nil,
            photo: screenshotCoverPhoto()
        )
    }

    /// The bundled Low Tide Radio cover, standing in for a photo the camera took.
    private static func screenshotCoverPhoto() -> CapturedPhoto? {
        screenshotCover()?.cgImage.map { CapturedPhoto(image: $0) }
    }

    /// A 3:4 portrait photo, like the camera's, with the cover as the focus the reading screen frames.
    private static func screenshotCameraPhoto() -> CapturedPhoto? {
        guard let cover = screenshotCover() else { return nil }
        let screen = UIScreen.main.bounds.size
        // Twice the screen height, so the photo still covers the screen once the cover is moved onto the frame.
        let size = CGSize(width: screen.height * 2 * 3 / 4, height: screen.height * 2)
        let side = min(300, screen.width - 40)
        let rect = CGRect(x: (size.width - side) / 2, y: (size.height - side) / 2, width: side, height: side)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            UIColor(white: 0.18, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            cover.draw(in: rect)
        }
        // cgImage is in pixels, so the point rect is scaled by the renderer's scale.
        let scale = image.scale
        let focus = CGRect(x: rect.minX * scale, y: rect.minY * scale, width: rect.width * scale, height: rect.height * scale)
        guard let display = image.cgImage, let recognition = display.cropping(to: focus) else { return nil }
        return CapturedPhoto(display: display, recognition: recognition, focus: focus)
    }

    private static func screenshotCover() -> UIImage? {
        FixtureURLProtocol.directory
            .flatMap { UIImage(contentsOfFile: $0.appendingPathComponent("low-tide-radio.jpg").path) }
    }

    /// With -openPickAlbum, runs the search for the fictional album and opens the list of matches.
    private func openPickAlbumIfRequested() async {
        guard ProcessInfo.processInfo.hasFlag("-openPickAlbum") else { return }
        let query = SearchQuery.words(SearchWordCleaner.words(from: FakeCoverReader.screenshotLines))
        guard let results = try? await search(query),
              case .pickAlbum(let albums, let code) = SearchRouting.route(results: results, for: query) else { return }
        router.push(.pickAlbum(albums, code: code))
    }
    #endif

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
        .environment(AccountStore.preview())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    RootView(discogsClient: previewClient)
        .environment(SettingsStore(defaults: UserDefaults(suiteName: "preview")!))
        .environment(AccountStore.preview())
        .preferredColorScheme(.dark)
}
#endif
