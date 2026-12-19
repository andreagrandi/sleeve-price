import Foundation

/// The ships-from names the Discogs marketplace accepts.
/// They differ from release-country names, for example "United Kingdom" instead of "UK".
public enum ShipsFrom {
    public static let regions: [String] = [
        "European Union", "Europe (Non-EU)", "North America", "Asia", "Oceania",
        "South America", "Central America & Caribbean", "Africa"
    ]

    public static let countries: [String] = [
        "Argentina", "Australia", "Austria", "Belgium", "Brazil", "Bulgaria", "Canada", "Chile", "China",
        "Colombia", "Croatia", "Cyprus", "Czech Republic", "Denmark", "Estonia", "Finland", "France",
        "Germany", "Greece", "Hong Kong", "Hungary", "Iceland", "Indonesia", "Ireland", "Israel", "Italy",
        "Jamaica", "Japan", "Latvia", "Lebanon", "Lithuania", "Luxembourg", "Malaysia", "Malta", "Mexico",
        "Netherlands", "New Zealand", "Nigeria", "Norway", "Peru", "Philippines", "Poland", "Portugal",
        "Romania", "Serbia", "Slovak Republic", "Slovenia", "South Africa", "South Korea", "Spain",
        "Sweden", "Switzerland", "Taiwan", "Thailand", "Turkey", "Ukraine", "United Kingdom",
        "United States", "Uruguay", "Venezuela"
    ]

    public static func isRegion(_ name: String) -> Bool {
        regions.contains(name)
    }
}
