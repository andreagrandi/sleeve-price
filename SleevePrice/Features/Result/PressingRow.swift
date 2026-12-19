import SleevePriceKit
import SwiftUI

/// One pressing: flag, country and year, label, catalogue number and format, then its price line.
struct PressingRow: View {
    let pressing: Pressing
    /// Nil while the stats are loading, which shows a shimmer.
    let priceLine: String?
    /// The pressing the user found by code. It gets an accent outline.
    var isScanned = false

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(heading)
                    .spTextStyle(.titleMd, tabular: true)
                    .foregroundStyle(isDimmed ? Color.sp.onSurfaceVariant : Color.sp.onSurface)
                    .accessibilityIdentifier("result.pressing.\(pressing.releaseID).heading")
                Text(detail)
                    .spTextStyle(.bodyMd)
                    .foregroundStyle(Color.sp.onSurfaceVariant)
                    .accessibilityIdentifier("result.pressing.\(pressing.releaseID).detail")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Group {
                if let priceLine {
                    Text(priceLine)
                        .spTextStyle(.labelMd, tabular: true)
                        .foregroundStyle(isDimmed ? Color.sp.onSurfaceVariant : Color.sp.onSurface)
                        .multilineTextAlignment(.trailing)
                        .accessibilityIdentifier("result.pressing.\(pressing.releaseID).price")
                } else {
                    ShimmerView(width: 96, height: 16)
                        .accessibilityIdentifier("result.pressing.\(pressing.releaseID).loading")
                }
            }
            .frame(minHeight: 22)
            Image(systemName: "chevron.right")
                .font(.system(size: 16))
                .foregroundStyle(Color.sp.onSurfaceVariant)
                .frame(minHeight: 22)
        }
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, Spacing.md)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .overlay {
            if isScanned {
                Radius.shape(Radius.lg).stroke(Color.sp.accent, lineWidth: 2)
            }
        }
        .contentShape(Rectangle())
    }

    private var isDimmed: Bool {
        priceLine == "None for sale"
    }

    private var heading: String {
        let country = pressing.country ?? "Unknown country"
        let place = [CountryFlag.emoji(for: pressing.country), country].compactMap { $0 }.joined(separator: " ")
        return [place, pressing.year.map(String.init)].compactMap { $0 }.joined(separator: " · ")
    }

    private var detail: String {
        [pressing.label, pressing.catalogueNumber, pressing.formatDescription.isEmpty ? nil : pressing.formatDescription]
            .compactMap { $0 }
            .joined(separator: " · ")
    }
}

#Preview("Light") {
    PressingRow(
        pressing: Pressing(
            releaseID: 1, title: "Let It Be", country: "UK", year: 1970, label: "Apple Records",
            catalogueNumber: "PCS 7096", formatDescription: "LP, Album", thumbURL: nil
        ),
        priceLine: "from €31 · 3 for sale"
    )
    .background(Color.sp.surfaceContainer)
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    PressingRow(
        pressing: Pressing(
            releaseID: 1, title: "Let It Be", country: "Germany", year: 1970, label: "Apple Records",
            catalogueNumber: "1C 062-04 433", formatDescription: "LP, Album", thumbURL: nil
        ),
        priceLine: nil
    )
    .background(Color.sp.surfaceContainer)
    .preferredColorScheme(.dark)
}
