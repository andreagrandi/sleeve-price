import Foundation

/// The currencies Discogs accepts in `curr_abbr`.
public enum Currency: String, CaseIterable, Sendable, Hashable, Codable {
    case usd = "USD"
    case gbp = "GBP"
    case eur = "EUR"
    case cad = "CAD"
    case aud = "AUD"
    case jpy = "JPY"
    case chf = "CHF"
    case mxn = "MXN"
    case brl = "BRL"
    case nzd = "NZD"
    case sek = "SEK"
    case zar = "ZAR"
}
