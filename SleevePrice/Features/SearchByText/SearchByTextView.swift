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
            if let message = model.message {
                Text(message)
                    .spTextStyle(.bodyMd)
                    .foregroundStyle(Color.sp.onSurfaceVariant)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("searchByText.message")
            }
            PrimaryButton(title: "Search on Discogs", isLoading: model.isSearching, action: runSearch)
                .disabled(!model.canSearch)
                .accessibilityIdentifier("searchByText.search")
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Spacing.pageMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
        .textInputAutocapitalization(.words)
        .autocorrectionDisabled()
        .onAppear { focus = .artist }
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

    private func prompt(_ text: String) -> Text {
        Text(text).foregroundColor(Color.sp.onSurfaceVariant)
    }

    private func field<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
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

    private func runSearch() {
        Task {
            guard let outcome = await model.submit() else { return }
            router.dismissSheet()
            switch outcome {
            case .noResults: break
            case .pickAlbum(let results): router.push(.pickAlbum(results))
            case .result(let selection): router.push(.result(selection))
            }
        }
    }
}

#if DEBUG
@MainActor
private func previewModel() -> SearchByTextModel {
    SearchByTextModel(search: { _ in [] })
}
#endif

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
