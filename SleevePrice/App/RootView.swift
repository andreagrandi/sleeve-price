import SleevePriceKit
import SwiftUI

/// The root of the app: a navigation stack on the camera with a sheet for text search.
struct RootView: View {
    private let loader: ResultModel.Loader
    @State private var router = AppRouter()
    /// One model for the app's lifetime, so the sheet reopens with the last typed values.
    @State private var searchModel: SearchByTextModel

    init(discogsClient: DiscogsClient) {
        loader = .live(client: discogsClient)
        _searchModel = State(initialValue: SearchByTextModel(
            recents: RecentSearchesStore(),
            search: { query throws(DiscogsError) in try await discogsClient.search(query) }
        ))
    }

    var body: some View {
        NavigationStack(path: $router.path) {
            CameraView()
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

    @ViewBuilder
    private func destination(for route: Route) -> some View {
        switch route {
        case .confirmSearch: ConfirmSearchView()
        case .pickAlbum(let results): PickAlbumView(results: results)
        case .result(let selection): ResultView(selection: selection, loader: loader)
        case .settings: SettingsView()
        case .couldNotRead: CouldNotReadView()
        }
    }
}

#if DEBUG
private let previewClient = DiscogsClient(credentials: DiscogsCredentials(key: "preview", secret: "preview"))
#endif

#Preview("Light") {
    RootView(discogsClient: previewClient).preferredColorScheme(.light)
}

#Preview("Dark") {
    RootView(discogsClient: previewClient).preferredColorScheme(.dark)
}
