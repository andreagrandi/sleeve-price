import Foundation

/// The Discogs media grades, best first.
public enum MediaCondition: String, CaseIterable, Sendable, Hashable, Codable {
    case mint = "Mint (M)"
    case nearMint = "Near Mint (NM or M-)"
    case veryGoodPlus = "Very Good Plus (VG+)"
    case veryGood = "Very Good (VG)"
    case goodPlus = "Good Plus (G+)"
    case good = "Good (G)"
    case fair = "Fair (F)"
    case poor = "Poor (P)"

    /// The short code shown in lists.
    public var shortCode: String {
        switch self {
        case .mint: "M"
        case .nearMint: "NM"
        case .veryGoodPlus: "VG+"
        case .veryGood: "VG"
        case .goodPlus: "G+"
        case .good: "G"
        case .fair: "F"
        case .poor: "P"
        }
    }

    /// The grade name Discogs uses, for example "Near Mint (NM or M-)".
    public var discogsName: String { rawValue }
}
