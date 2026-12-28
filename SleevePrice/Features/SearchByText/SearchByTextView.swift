import SleevePriceKit
import SwiftUI

/// The sheet where the user types an artist, a title, a barcode or a catalogue number.
struct SearchByTextView: View {
    private enum Field: Hashable {
        case artist
        case title
        case code
    }

    @Environment(AppRouter.self) private var router
    @State private var model: SearchByTextModel
    @FocusState private var focus: Field?

    init(model: SearchByTextModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        VStack(spacing: Spacing.lg) {
            header
                .padding(.horizontal, Spacing.pageMargin)
            if let status = model.status {
                // StatusView sets its own page margins.
                statusView(status)
            } else {
                ScrollView {
                    content
                }
                .scrollDismissesKeyboard(.interactively)
                .padding(.horizontal, Spacing.pageMargin)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
        .textInputAutocapitalization(.words)
        .autocorrectionDisabled()
        .onAppear {
            #if DEBUG
            // The screenshot for this screen shows the recent searches, which the keyboard would cover.
            // The same flag hides the debug paste field.
            if ProcessInfo.processInfo.hasFlag("-openSearchByText") { return }
            #endif
            focus = .artist
        }
    }

    private var content: some View {
        VStack(spacing: Spacing.lg) {
            VStack(spacing: Spacing.md) {
                field(label: "Artist") {
                    TextField("", text: $model.artist, prompt: prompt("The Beatles"))
                        .focused($focus, equals: .artist)
                        .submitLabel(.next)
                        .onSubmit { focus = .title }
                        .accessibilityIdentifier("searchByText.artist")
                }
                field(label: "Title") {
                    TextField("", text: $model.title, prompt: prompt("Let It Be"))
                        .focused($focus, equals: .title)
                        .submitLabel(.next)
                        .onSubmit { focus = .code }
                        .accessibilityIdentifier("searchByText.titleField")
                }
                field(label: "Barcode or catalogue no.") {
                    TextField("", text: $model.code, prompt: prompt("PCS 7096 or 509996..."))
                        .keyboardType(.numbersAndPunctuation)
                        .textInputAutocapitalization(.characters)
                        .focused($focus, equals: .code)
                        .submitLabel(.search)
                        .onSubmit(runSearch)
                        .accessibilityIdentifier("searchByText.code")
                }
            }
            PrimaryButton(title: "Search on Discogs", isLoading: model.isSearching, action: runSearch)
                .disabled(!model.canSearch)
                .accessibilityIdentifier("searchByText.search")
            if !model.recents.searches.isEmpty {
                recentSearches
            }
            #if DEBUG
            if !ProcessInfo.processInfo.hasFlag("-openSearchByText") {
                pastedTextField
            }
            #endif
        }
        .padding(.bottom, Spacing.lg)
    }

    @ViewBuilder
    private func statusView(_ status: StatusContent) -> some View {
        if status == .noResults {
            StatusView(
                content: status,
                primaryAction: .init(title: "Edit search", accessibilityIdentifier: "status.editSearch", handler: model.editSearch)
            )
        } else {
            RetryStatusView(
                content: status,
                canRetry: { model.canRetry },
                onRetry: { run { await model.retry() } },
                onEdit: model.editSearch,
                onSignIn: { signIn in run { await model.retry(afterSignIn: signIn) } }
            )
        }
    }

    private var recentSearches: some View {
        VStack(spacing: Spacing.sm) {
            HStack {
                Text("Recent searches")
                    .spTextStyle(.labelMd)
                    .foregroundStyle(Color.sp.onSurfaceVariant)
                Spacer()
                Button("Clear", action: model.recents.clear)
                    .buttonStyle(TextPressStyle(foreground: Color.sp.accentBright, pressedForeground: Color.sp.accent))
                    .spTextStyle(.labelMd)
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityIdentifier("searchByText.clearRecent")
            }
            .padding(.horizontal, Spacing.xs)
            VStack(spacing: 0) {
                ForEach(Array(model.recents.searches.enumerated()), id: \.element.date) { index, recent in
                    if index > 0 {
                        Divider().overlay(Color.sp.outlineVariant)
                    }
                    Button {
                        model.apply(recent)
                        runSearch()
                    } label: {
                        HStack(spacing: Spacing.md) {
                            Image(systemName: "clock")
                                .font(.system(size: 18))
                                .foregroundStyle(Color.sp.onSurfaceVariant)
                            Text(recent.rowText)
                                .spTextStyle(.bodyMd)
                                .foregroundStyle(Color.sp.onSurface)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, Spacing.lg)
                        .padding(.vertical, Spacing.sm)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressedBackgroundStyle(pressedBackground: Color.sp.surfaceContainerHigh))
                    .accessibilityIdentifier("searchByText.recent.\(index)")
                }
            }
            .background(Color.sp.surfaceContainer, in: Radius.shape(Radius.lg))
            .clipShape(Radius.shape(Radius.lg))
            .overlay(Radius.shape(Radius.lg).stroke(Color.sp.outlineVariant, lineWidth: 1))
        }
    }

    private var header: some View {
        ZStack {
            Text("Search by text")
                .spTextStyle(.titleLg)
                .foregroundStyle(Color.sp.onSurface)
                .accessibilityIdentifier("searchByText.title")
            HStack {
                Spacer()
                IconButton(systemImage: "xmark", accessibilityLabel: "Close", action: router.dismissSheet)
                    .accessibilityIdentifier("searchByText.close")
            }
        }
        .padding(.top, Spacing.lg)
        .padding(.bottom, Spacing.xs)
    }

    private func prompt(_ text: LocalizedStringKey) -> Text {
        Text(text).foregroundColor(Color.sp.onSurfaceVariant)
    }

    private func field<Content: View>(label: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(label)
                .spTextStyle(.labelMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
            content()
                .spTextStyle(.bodyLg)
                .foregroundStyle(Color.sp.onSurface)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.md)
                .frame(minHeight: 48)
                .background(Color.sp.surfaceContainer, in: Radius.shape(Radius.md))
                .overlay(Radius.shape(Radius.md).stroke(Color.sp.outlineVariant, lineWidth: 1))
        }
    }

    #if DEBUG
    private var pastedTextField: some View {
        VStack(spacing: Spacing.md) {
            field(label: "Debug: paste raw OCR text") {
                TextField("", text: $model.pastedText, prompt: prompt("One line of cover text per line"), axis: .vertical)
                    .lineLimit(4...8)
                    .textInputAutocapitalization(.never)
                    .accessibilityIdentifier("searchByText.pastedText")
            }
            SecondaryButton(title: "Clean up and confirm", action: confirmPastedText)
                .disabled(SearchByTextModel.pastedWords(from: model.pastedText).isEmpty)
                .accessibilityIdentifier("searchByText.confirmPasted")
        }
    }

    private func confirmPastedText() {
        let words = SearchByTextModel.pastedWords(from: model.pastedText)
        guard !words.isEmpty else { return }
        router.dismissSheet()
        router.push(.confirmSearch(.init(words: words, barcode: nil, photo: nil)))
    }
    #endif

    private func runSearch() {
        run { await model.submit() }
    }

    private func run(_ search: @escaping () async -> SearchOutcome?) {
        Task {
            guard let outcome = await search() else { return }
            router.dismissSheet()
            switch outcome {
            case .noResults: break
            case .pickAlbum(let results, let code): router.push(.pickAlbum(results, code: code))
            case .result(let source): router.push(.result(source))
            }
        }
    }
}

#if DEBUG
@MainActor
private func previewModel() -> SearchByTextModel {
    SearchByTextModel(recents: RecentSearchesStore(defaults: UserDefaults(suiteName: "preview")!), search: { _ in [] })
}

#Preview("Light") {
    SearchByTextView(model: previewModel())
        .environment(AppRouter())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    SearchByTextView(model: previewModel())
        .environment(AppRouter())
        .preferredColorScheme(.dark)
}
#endif
