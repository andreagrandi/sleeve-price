import SwiftUI

/// Lets the user fix the words read from the cover before searching Discogs.
struct ConfirmSearchView: View {
    @State private var model: ConfirmSearchModel
    @State private var editingIndex: Int?
    @State private var editText = ""
    @State private var refinement = ""
    @FocusState private var focusedChip: Int?
    @FocusState private var refineFocused: Bool
    @Environment(AppRouter.self) private var router

    init(model: ConfirmSearchModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if let status = model.status {
                statusView(status)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.xl) {
                        if model.photo != nil {
                            capturedCover
                        }
                        chipsSection
                        refineSection
                    }
                    .padding(.horizontal, Spacing.pageMargin)
                    .padding(.top, Spacing.sm)
                }
                .scrollDismissesKeyboard(.interactively)
                footer
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }

    private var header: some View {
        ZStack {
            Text("Confirm search")
                .spTextStyle(.titleLg)
                .foregroundStyle(Color.sp.onSurface)
                .accessibilityIdentifier("confirmSearch.title")
            HStack {
                IconButton(systemImage: "arrow.left", accessibilityLabel: "Back to camera", action: router.pop)
                    .accessibilityIdentifier("header.back")
                Spacer()
            }
        }
        .padding(.horizontal, Spacing.pageMargin)
        .padding(.vertical, Spacing.sm)
        .frame(minHeight: 44)
    }

    private var capturedCover: some View {
        HStack(spacing: Spacing.lg) {
            if let photo = model.photo {
                Image(photo.recognition, scale: 1, label: Text("Captured cover"))
                    .resizable()
                    .scaledToFill()
                    .frame(width: 80, height: 80)
                    .clipShape(Radius.shape(Radius.md))
                    .overlay(Radius.shape(Radius.md).stroke(Color.sp.outlineVariant, lineWidth: 1))
                    .accessibilityIdentifier("confirmSearch.photo")
            }
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Captured cover")
                    .spTextStyle(.bodyMd)
                    .foregroundStyle(Color.sp.onSurfaceVariant)
                if let badge = model.barcodeBadgeTitle {
                    BadgeView(title: badge, systemImage: "checkmark.circle.fill", tint: Color.sp.success)
                        .accessibilityIdentifier("confirmSearch.badge")
                }
            }
            Spacer(minLength: 0)
        }
        .padding(Spacing.md)
        .background(Color.sp.surfaceContainer, in: Radius.shape(Radius.lg))
        .overlay(Radius.shape(Radius.lg).stroke(Color.sp.outlineVariant, lineWidth: 1))
    }

    private var chipsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack(alignment: .firstTextBaseline) {
                Text("We read:")
                    .spTextStyle(.headlineMd)
                    .foregroundStyle(Color.sp.onSurface)
                Spacer()
                Text("Tap word to edit")
                    .spTextStyle(.labelSm)
                    .foregroundStyle(Color.sp.onSurfaceVariant)
                    .accessibilityIdentifier("confirmSearch.hint")
            }
            FlowLayout {
                ForEach(Array(model.chips.enumerated()), id: \.offset) { index, word in
                    if editingIndex == index {
                        chipField(index: index)
                    } else {
                        WordChip(
                            text: word,
                            onEdit: { beginEditing(index) },
                            onRemove: { model.removeChip(at: index) },
                            identifier: "confirmSearch.chip.\(index)"
                        )
                    }
                }
            }
        }
    }

    private func chipField(index: Int) -> some View {
        TextField("", text: $editText)
            .spTextStyle(.labelLg)
            .foregroundStyle(Color.sp.onSurface)
            .focused($focusedChip, equals: index)
            .submitLabel(.done)
            .onSubmit { commitEdit() }
            .autocorrectionDisabled()
            .padding(.horizontal, Spacing.lg)
            .frame(minWidth: 88, minHeight: 40)
            .fixedSize(horizontal: true, vertical: false)
            .background(Color.sp.surfaceContainerHigh, in: Radius.full)
            .overlay(Radius.full.stroke(Color.sp.accent, lineWidth: 2))
            .onChange(of: focusedChip) { _, focus in
                if focus != index, editingIndex == index { commitEdit() }
            }
            .accessibilityIdentifier("confirmSearch.chipField.\(index)")
    }

    private var refineSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Refine query")
                .spTextStyle(.labelMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
            HStack(spacing: Spacing.md) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.sp.onSurfaceVariant)
                TextField("", text: $refinement, prompt: Text("Add or type artist / title"))
                    .spTextStyle(.bodyLg)
                    .foregroundStyle(Color.sp.onSurface)
                    .focused($refineFocused)
                    .submitLabel(.done)
                    .onSubmit {
                        model.addRefinement(refinement)
                        refinement = ""
                    }
                    .accessibilityIdentifier("confirmSearch.refine")
            }
            .padding(.horizontal, Spacing.lg)
            .frame(minHeight: 48)
            .background(Color.sp.surfaceContainer, in: Radius.shape(Radius.md))
            .overlay(Radius.shape(Radius.md).stroke(Color.sp.outlineVariant, lineWidth: 1))
        }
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

    private var footer: some View {
        VStack(spacing: Spacing.md) {
            PrimaryButton(title: "Search", isLoading: model.isSearching, action: runSearch)
                .disabled(!model.canSearch || model.isSearching)
                .accessibilityIdentifier("confirmSearch.search")
            SecondaryButton(title: "Retake photo", style: .text, action: router.scanAnother)
                .accessibilityIdentifier("confirmSearch.retake")
        }
        .padding(.horizontal, Spacing.pageMargin)
        .padding(.top, Spacing.lg)
        .padding(.bottom, Spacing.lg)
    }

    private func beginEditing(_ index: Int) {
        guard model.chips.indices.contains(index) else { return }
        editText = model.chips[index]
        editingIndex = index
        focusedChip = index
    }

    private func commitEdit() {
        guard let index = editingIndex else { return }
        editingIndex = nil
        model.commitEdit(at: index, text: editText)
    }

    private func runSearch() {
        commitEdit()
        run { await model.submit() }
    }

    private func run(_ search: @escaping () async -> SearchOutcome?) {
        Task {
            guard let outcome = await search() else { return }
            switch outcome {
            case .noResults: break
            case .pickAlbum(let results, let code): router.push(.pickAlbum(results, code: code))
            case .result(let source): router.push(.result(source))
            }
        }
    }
}
