import SleevePriceKit
import SwiftUI

/// The Pressings section of the result: a heading and one row per vinyl pressing.
struct PressingListView: View {
    let model: ResultModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Pressings")
                .spTextStyle(.headlineMd)
                .foregroundStyle(Color.sp.onSurface)
            filterChips
            switch model.loadState {
            case .idle, .loading:
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.xl)
                    .accessibilityIdentifier("result.pressings.loading")
            case .failed(let message):
                Text(message)
                    .spTextStyle(.bodyMd)
                    .foregroundStyle(Color.sp.onSurfaceVariant)
                    .accessibilityIdentifier("result.pressings.error")
            case .loaded:
                if model.visiblePressings.isEmpty, model.isFilling {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.xl)
                        .accessibilityIdentifier("result.pressings.loading")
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

    private var filterChips: some View {
        HStack(spacing: Spacing.sm) {
            Menu {
                Picker("Country of pressing", selection: countryBinding) {
                    Text("Any").tag(String?.none)
                    ForEach(model.availableCountries, id: \.self) { country in
                        Text(country).tag(String?.some(country))
                    }
                }
            } label: {
                FilterChip(title: "Country of pressing", selectedValue: model.filters.country, action: {})
                    .allowsHitTesting(false)
            }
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
                PressingRow(pressing: pressing, priceLine: model.priceLine(for: pressing))
                    .onAppear { model.rowAppeared(releaseID: pressing.releaseID) }
            }
        }
        .background(Color.sp.surfaceContainer)
        .clipShape(Radius.shape(Radius.lg))
        .overlay(Radius.shape(Radius.lg).stroke(Color.sp.outlineVariant, lineWidth: 1))
    }
}
