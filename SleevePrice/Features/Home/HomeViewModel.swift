import Observation
import SleevePriceKit

@Observable
@MainActor
final class HomeViewModel {
    let title = "Sleeve Price"
    let version = SleevePriceKit.version
}
