import Testing
@testable import SleevePrice

@MainActor
struct HomeViewModelTests {
    @Test func titleIsAppName() {
        let viewModel = HomeViewModel()
        #expect(viewModel.title == "Sleeve Price")
        #expect(!viewModel.version.isEmpty)
    }
}
