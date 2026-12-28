import Foundation

/// Turns a Discogs country name into a flag emoji.
public enum CountryFlag {
    /// Returns nil for regions such as Europe, UK & Europe, Worldwide and Unknown, and for names not in the table.
    public static func emoji(for country: String?) -> String? {
        guard let country, let code = codes[country] else { return nil }
        return code.unicodeScalars
            .compactMap { UnicodeScalar(0x1F1E6 + $0.value - 65) }
            .map { String($0) }
            .joined()
    }

    /// Country names as Discogs writes them, sorted, for the Settings choice lists.
    public static let countryNames: [String] = (Array(codes.keys) + ["Europe"]).sorted()

    public static func regionCode(for name: String) -> String? {
        switch name {
        case "United Kingdom": "GB"
        case "United States": "US"
        case "Slovak Republic": "SK"
        // A modern flag does not give the right name for a former country.
        case "Czechoslovakia", "Yugoslavia": nil
        default: codes[name]
        }
    }

    private static let codes: [String: String] = [
        "UK": "GB", "US": "US", "Canada": "CA", "Germany": "DE", "France": "FR", "Italy": "IT", "Spain": "ES",
        "Netherlands": "NL", "Belgium": "BE", "Japan": "JP", "Australia": "AU", "New Zealand": "NZ",
        "Sweden": "SE", "Norway": "NO", "Denmark": "DK", "Finland": "FI", "Ireland": "IE", "Portugal": "PT",
        "Switzerland": "CH", "Austria": "AT", "Greece": "GR", "Turkey": "TR", "Brazil": "BR", "Argentina": "AR",
        "Mexico": "MX", "Chile": "CL", "Colombia": "CO", "Venezuela": "VE", "Uruguay": "UY", "Peru": "PE",
        "South Africa": "ZA", "Israel": "IL", "India": "IN", "China": "CN", "Hong Kong": "HK", "Taiwan": "TW",
        "South Korea": "KR", "Singapore": "SG", "Malaysia": "MY", "Thailand": "TH", "Indonesia": "ID",
        "Philippines": "PH", "Poland": "PL", "Czech Republic": "CZ", "Czechoslovakia": "CZ", "Slovakia": "SK",
        "Hungary": "HU", "Romania": "RO", "Bulgaria": "BG", "Croatia": "HR", "Serbia": "RS", "Slovenia": "SI",
        "Russia": "RU", "Ukraine": "UA", "Iceland": "IS", "Luxembourg": "LU", "Yugoslavia": "RS",
        "Jamaica": "JM", "Cuba": "CU", "Egypt": "EG", "Nigeria": "NG", "Lebanon": "LB", "Pakistan": "PK",
        "Estonia": "EE", "Latvia": "LV", "Lithuania": "LT", "Malta": "MT", "Cyprus": "CY"
    ]
}
