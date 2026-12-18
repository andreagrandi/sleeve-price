import SwiftUI

struct HomeView: View {
    @State private var viewModel = HomeViewModel()

    var body: some View {
        Text(viewModel.title)
            .font(.largeTitle)
            .accessibilityIdentifier("homeTitle")
    }
}

#Preview {
    HomeView()
}
