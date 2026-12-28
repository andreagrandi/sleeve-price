import Foundation
import SleevePriceKit

/// Keep Discogs names in filters, saved settings and marketplace links.
/// Only translate the labels shown on screen.
enum DiscogsLabels {
    private static let language = Bundle.main.preferredLocalizations.first ?? "en"
    private static let locale = Locale(identifier: language)

    static func country(_ name: String) -> String {
        guard language != "en" else { return name }
        if let code = CountryFlag.regionCode(for: name) {
            return locale.localizedString(forRegionCode: code) ?? name
        }
        switch name {
        case "European Union": return String(localized: "European Union")
        case "Europe (Non-EU)": return String(localized: "Europe (Non-EU)")
        case "North America": return String(localized: "North America")
        case "South America": return String(localized: "South America")
        case "Central America & Caribbean": return String(localized: "Central America & Caribbean")
        case "Europe": return String(localized: "Europe")
        case "UK & Europe": return String(localized: "UK & Europe")
        case "Worldwide": return String(localized: "Worldwide")
        case "Unknown": return String(localized: "Unknown country")
        case "Czechoslovakia": return String(localized: "Czechoslovakia")
        case "Yugoslavia": return String(localized: "Yugoslavia")
        default: return name
        }
    }

    static func sortedCountries(_ names: [String]) -> [String] {
        guard language != "en" else { return names }
        return names.map { (name: $0, label: country($0)) }
            .sorted { $0.label.localizedStandardCompare($1.label) == .orderedAscending }
            .map(\.name)
    }

    static func condition(_ condition: MediaCondition) -> String {
        switch condition {
        case .mint: String(localized: "Mint (M)")
        case .nearMint: String(localized: "Near Mint (NM or M-)")
        case .veryGoodPlus: String(localized: "Very Good Plus (VG+)")
        case .veryGood: String(localized: "Very Good (VG)")
        case .goodPlus: String(localized: "Good Plus (G+)")
        case .good: String(localized: "Good (G)")
        case .fair: String(localized: "Fair (F)")
        case .poor: String(localized: "Poor (P)")
        }
    }
}
