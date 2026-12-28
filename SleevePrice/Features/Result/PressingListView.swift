import SleevePriceKit
import SwiftUI

/// The Pressings section of the result: a heading and one row per vinyl pressing.
struct PressingListView: View {
    let model: ResultModel
    var onOpen: (Pressing) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Pressings")
                .spTextStyle(.headlineMd)
                .foregroundStyle(Color.sp.onSurface)
            if model.hasMaster {
                filterChips
            }
            scannedBadge
            switch model.loadState {
            case .idle, .loading:
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.xl)
                    .accessibilityIdentifier("result.pressings.loading")
            case .failed:
                EmptyView()
            case .loaded:
                if model.visiblePressings.isEmpty, model.isFilling {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.xl)
                        .accessibilityIdentifier("result.pressings.loading")
                } else if model.visiblePressings.isEmpty, model.pageError != nil {
                    // The header shows the error and "Try again".
                    EmptyView()
                } else if model.visiblePressings.isEmpty {
                    Text("No pressings match these filters.")
                        .spTextStyle(.bodyMd)
                        .foregroundStyle(Color.sp.onSurfaceVariant)
                        .accessibilityIdentifier("result.pressings.empty")
                } else {
                    list
                }
            }
        }
    }

    @ViewBuilder
    private var scannedBadge: some View {
        if let code = model.scannedCode, model.scannedPressing != nil {
            BadgeView(title: Self.badgeTitle(for: code), systemImage: "checkmark.circle.fill", tint: Color.sp.success)
                .accessibilityIdentifier("result.scannedBadge")
        }
    }

    static func badgeTitle(for code: ScannedCode) -> String {
        switch code {
        case .barcode(let value): String(localized: "Barcode found · \(value)")
        case .catalogueNumber(let value): String(localized: "Catalogue no. found · \(value)")
        }
    }

    private var filterChips: some View {
        let countryName = model.filters.country.map(DiscogsLabels.country)
        return FlowLayout {
            Menu {
                Picker("Country of pressing", selection: countryBinding) {
                    Text("Any").tag(String?.none)
                    ForEach(DiscogsLabels.sortedCountries(model.availableCountries), id: \.self) { country in
                        Text(DiscogsLabels.country(country)).tag(String?.some(country))
                    }
                }
            } label: {
                FilterChip(title: "Country of pressing", selectedValue: countryName, action: {})
                    .allowsHitTesting(false)
            }
            .accessibilityLabel("Country of pressing")
            .accessibilityValue(countryName ?? String(localized: "Any"))
            .accessibilityIdentifier("result.filter.country")
            Menu {
                Picker("Year", selection: yearBinding) {
                    Text("Any").tag(Int?.none)
                    ForEach(model.availableYears.reversed(), id: \.self) { year in
                        Text(String(year)).tag(Int?.some(year))
                    }
                }
            } label: {
                FilterChip(title: "Year", selectedValue: model.filters.year.map(String.init), action: {})
                    .allowsHitTesting(false)
            }
            .accessibilityIdentifier("result.filter.year")
            ToggleChip(title: "For sale only", isOn: forSaleBinding)
                .accessibilityIdentifier("result.filter.forSale")
        }
    }

    private var countryBinding: Binding<String?> {
        Binding(get: { model.filters.country }, set: { model.selectCountry($0) })
    }

    private var yearBinding: Binding<Int?> {
        Binding(get: { model.filters.year }, set: { model.selectYear($0) })
    }

    private var forSaleBinding: Binding<Bool> {
        Binding(get: { model.filters.forSaleOnly }, set: { model.setForSaleOnly($0) })
    }

    private var list: some View {
        LazyVStack(spacing: 0) {
            ForEach(Array(model.visiblePressings.enumerated()), id: \.element.releaseID) { index, pressing in
                if index > 0 {
                    Rectangle().fill(Color.sp.outlineVariant).frame(height: 1)
                }
                Button {
                    onOpen(pressing)
                } label: {
                    PressingRow(
                        pressing: pressing,
                        priceLine: model.priceLine(for: pressing),
                        isDimmed: model.isUnavailableForSale(pressing),
                        isScanned: pressing.releaseID == model.scannedPressing?.releaseID
                    )
                }
                .buttonStyle(PressedBackgroundStyle(pressedBackground: Color.sp.surfaceContainerHigh))
                .accessibilityIdentifier("result.pressing.\(pressing.releaseID)")
                // Not onAppear: the lazy stack also prepares rows off screen, and each would cost a request.
                .onScrollVisibilityChange(threshold: 0.1) { isVisible in
                    model.rowVisibilityChanged(releaseID: pressing.releaseID, isVisible: isVisible)
                }
            }
        }
        .background(Color.sp.surfaceContainer)
        .clipShape(Radius.shape(Radius.lg))
        .overlay(Radius.shape(Radius.lg).stroke(Color.sp.outlineVariant, lineWidth: 1))
    }
}
