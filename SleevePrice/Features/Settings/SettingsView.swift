import SleevePriceKit
import SwiftUI

/// A settings list the user can open from the camera or the result.
enum SettingsChoice: Hashable {
    case currency
    case condition
    case shipsFrom
    case preferredCountry
}

/// The settings screen: grouped rows, each opening a list of choices.
struct SettingsView: View {
    @Environment(AppRouter.self) private var router
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: "Settings", titleIdentifier: "settings.title")
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    TwoLineList {
                        row("Currency", value: settings.currency.displayName, choice: .currency, id: "settings.currency")
                    }
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("When opening Discogs")
                            .spTextStyle(.labelMd)
                            .textCase(.uppercase)
                            .foregroundStyle(Color.sp.onSurfaceVariant)
                            .padding(.horizontal, Spacing.sm)
                            .accessibilityIdentifier("settings.group.discogs")
                        TwoLineList {
                            row(
                                "Minimum media condition",
                                value: settings.minimumCondition?.shortCode ?? String(localized: "Any"),
                                choice: .condition,
                                id: "settings.condition"
                            )
                            row(
                                "Ships from",
                                value: settings.shipsFrom.map(DiscogsLabels.country) ?? String(localized: "Any"),
                                choice: .shipsFrom,
                                id: "settings.shipsFrom"
                            )
                        }
                    }
                    TwoLineList {
                        row(
                            "Preferred country of pressing",
                            value: settings.preferredCountry.map(DiscogsLabels.country) ?? String(localized: "None"),
                            choice: .preferredCountry,
                            id: "settings.preferredCountry"
                        )
                    }
                    DiscogsAccountSection()
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        TwoLineList {
                            row("About Sleeve Price", value: "v\(AppVersion.version)", route: .about, id: "settings.about")
                            row("Discogs attribution", value: nil, route: .discogsAttribution, id: "settings.attribution")
                        }
                        Text("Photos are processed on your iPhone and never uploaded.")
                            .spTextStyle(.labelSm)
                            .foregroundStyle(Color.sp.onSurfaceVariant)
                            .padding(.horizontal, Spacing.sm)
                            .accessibilityIdentifier("settings.privacyNote")
                    }
                }
                .padding(.horizontal, Spacing.pageMargin)
                .padding(.bottom, Spacing.section)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }

    private func row(_ title: LocalizedStringKey, value: String, choice: SettingsChoice, id: String) -> some View {
        row(title, value: value, route: .settingsChoice(choice), id: id)
    }

    private func row(_ title: LocalizedStringKey, value: String?, route: Route, id: String) -> some View {
        Button {
            router.push(route)
        } label: {
            HStack(spacing: Spacing.md) {
                Text(title)
                    .spTextStyle(.bodyLg)
                    .foregroundStyle(Color.sp.onSurface)
                Spacer(minLength: Spacing.md)
                if let value {
                    Text(value)
                        .spTextStyle(.bodyMd)
                        .foregroundStyle(Color.sp.onSurfaceVariant)
                        .multilineTextAlignment(.trailing)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.sp.onSurfaceVariant)
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.md)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressedBackgroundStyle(pressedBackground: Color.sp.surfaceContainerHigh))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id)
    }
}

/// The list of choices for one setting, with a checkmark on the selected value.
struct SettingsChoiceView: View {
    let choice: SettingsChoice
    @Environment(AppRouter.self) private var router
    @Environment(SettingsStore.self) private var settings

    private struct Option: Identifiable {
        let id: String
        let title: String
        let isSelected: Bool
        let select: () -> Void
    }

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: title, titleIdentifier: "settings.choice.title")
            ScrollView {
                TwoLineList {
                    ForEach(options) { option in
                        Button {
                            option.select()
                            router.pop()
                        } label: {
                            HStack {
                                Text(option.title)
                                    .spTextStyle(.bodyLg)
                                    .foregroundStyle(Color.sp.onSurface)
                                Spacer()
                                if option.isSelected {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Color.sp.accent)
                                }
                            }
                            .padding(.horizontal, Spacing.lg)
                            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressedBackgroundStyle(pressedBackground: Color.sp.surfaceContainerHigh))
                        .accessibilityAddTraits(option.isSelected ? .isSelected : [])
                        .accessibilityIdentifier("settings.choice.\(option.id)")
                    }
                }
                .padding(.horizontal, Spacing.pageMargin)
                .padding(.bottom, Spacing.section)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }

    private var title: LocalizedStringKey {
        switch choice {
        case .currency: "Currency"
        case .condition: "Minimum media condition"
        case .shipsFrom: "Ships from"
        case .preferredCountry: "Preferred country"
        }
    }

    private var options: [Option] {
        switch choice {
        case .currency:
            return Currency.allCases.map { currency in
                Option(
                    id: currency.rawValue, title: currency.displayName,
                    isSelected: settings.currency == currency, select: { settings.setCurrency(currency) }
                )
            }
        case .condition:
            let any = Option(
                id: "any", title: String(localized: "Any"), isSelected: settings.minimumCondition == nil,
                select: { settings.setMinimumCondition(nil) }
            )
            return [any] + MediaCondition.allCases.map { condition in
                Option(
                    id: condition.shortCode, title: DiscogsLabels.condition(condition),
                    isSelected: settings.minimumCondition == condition,
                    select: { settings.setMinimumCondition(condition) }
                )
            }
        case .shipsFrom:
            let any = Option(
                id: "any", title: String(localized: "Any"), isSelected: settings.shipsFrom == nil,
                select: { settings.setShipsFrom(nil) }
            )
            return [any] + (ShipsFrom.regions + DiscogsLabels.sortedCountries(ShipsFrom.countries)).map { name in
                Option(
                    id: name, title: DiscogsLabels.country(name), isSelected: settings.shipsFrom == name,
                    select: { settings.setShipsFrom(name) }
                )
            }
        case .preferredCountry:
            return countryOptions(anyTitle: String(localized: "None"), selected: settings.preferredCountry, select: settings.setPreferredCountry)
        }
    }

    private func countryOptions(anyTitle: String, selected: String?, select: @escaping (String?) -> Void) -> [Option] {
        let first = Option(id: "any", title: anyTitle, isSelected: selected == nil, select: { select(nil) })
        return [first] + DiscogsLabels.sortedCountries(CountryFlag.countryNames).map { name in
            Option(id: name, title: DiscogsLabels.country(name), isSelected: selected == name, select: { select(name) })
        }
    }
}

#if DEBUG
#Preview("Light") {
    SettingsView()
        .environment(AppRouter())
        .environment(SettingsStore(defaults: UserDefaults(suiteName: "preview")!))
        .environment(AccountStore.preview())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    SettingsView()
        .environment(AppRouter())
        .environment(SettingsStore(defaults: UserDefaults(suiteName: "preview")!))
        .environment(AccountStore.preview(username: "example"))
        .preferredColorScheme(.dark)
}
#endif
