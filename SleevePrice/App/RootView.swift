import SwiftUI

/// The root of the app: a navigation stack on the camera with a sheet for text search.
struct RootView: View {
    @State private var router = AppRouter()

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
                SearchByTextView()
            }
        }
        .environment(router)
    }

    @ViewBuilder
    private func destination(for route: Route) -> some View {
        switch route {
        case .confirmSearch: ConfirmSearchView()
        case .pickAlbum: PickAlbumView()
        case .result: ResultView()
        case .settings: SettingsView()
        case .couldNotRead: CouldNotReadView()
        }
    }
}

#Preview("Light") {
    RootView().preferredColorScheme(.light)
}

#Preview("Dark") {
    RootView().preferredColorScheme(.dark)
}
