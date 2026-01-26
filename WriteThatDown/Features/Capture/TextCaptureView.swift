import SwiftUI

struct TextCaptureView: View {
    @Environment(\.dismiss) private var dismiss

    @ObservedObject var captureManager: CaptureManager

    @State private var text = ""
    @State private var useManualCategory = false
    @State private var manualCategory: Category = .note
    @State private var appearAnimation = false
    @State private var isProcessing = false
    @FocusState private var isTextFocused: Bool

    var body: some View {
        ZStack {
            Theme.base.ignoresSafeArea()

            VStack(spacing: 0) {
                // Custom header
                HStack {
                    Text("Type Thought")
                        .font(ThemeTypography.title2)
                        .foregroundStyle(Theme.red)

                    Spacer()

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(Theme.subtext0)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
                .padding(.bottom, 16)

                ScrollView {
                    VStack(spacing: 24) {
                        // Text input area
                        ZStack(alignment: .topLeading) {
                            TextEditor(text: $text)
                                .focused($isTextFocused)
                                .font(ThemeTypography.body)
                                .foregroundStyle(Theme.text)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: 150)
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                                        .fill(Theme.surface0)
                                )
                                .disabled(isProcessing)
                                .opacity(isProcessing ? 0.6 : 1)

                            if text.isEmpty && !isTextFocused {
                                Text("What's on your mind?")
                                    .font(ThemeTypography.body)
                                    .foregroundStyle(Theme.subtext1)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 20)
                                    .allowsHitTesting(false)
                            }
                        }

                        // Manual category toggle
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Set category manually")
                                        .font(ThemeTypography.body)
                                        .foregroundStyle(Theme.text)

                                    Text("Skip AI categorization")
                                        .font(ThemeTypography.caption)
                                        .foregroundStyle(Theme.subtext0)
                                }

                                Spacer()

                                Toggle("", isOn: $useManualCategory)
                                    .tint(Theme.teal)
                            }
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                                    .fill(Theme.surface0)
                            )

                            // Category picker
                            if useManualCategory {
                                HStack(spacing: 10) {
                                    ForEach(Category.allCases) { category in
                                        ManualCategoryButton(
                                            category: category,
                                            isSelected: manualCategory == category
                                        ) {
                                            withAnimation(.spring(response: 0.3)) {
                                                manualCategory = category
                                            }
                                        }
                                    }
                                }
                                .transition(.opacity.combined(with: .move(edge: .top)))
                            }
                        }

                        // Submit button
                        Button {
                            submitText()
                        } label: {
                            HStack(spacing: 8) {
                                if isProcessing {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.9)

                                    Text("Analyzing...")
                                        .font(ThemeTypography.headline)
                                } else {
                                    Image(systemName: useManualCategory ? "checkmark" : "sparkles")
                                        .font(.system(size: 14, weight: .semibold))

                                    Text(useManualCategory ? "Save" : "Analyze & Save")
                                        .font(ThemeTypography.headline)
                                }
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                                    .fill(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isProcessing ? AnyShapeStyle(Theme.surface2) : AnyShapeStyle(LinearGradient(
                                        colors: [Theme.teal, Theme.green],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )))
                            )
                            .shadow(
                                color: text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isProcessing
                                    ? .clear
                                    : Theme.teal.opacity(0.3),
                                radius: 8,
                                x: 0,
                                y: 4
                            )
                        }
                        .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isProcessing)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
            }
            .opacity(appearAnimation ? 1 : 0)
            .offset(y: appearAnimation ? 0 : 10)
        }
        .onTapGesture {
            isTextFocused = false
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                isTextFocused = true
            }
            withAnimation(.easeOut(duration: 0.4)) {
                appearAnimation = true
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Theme.base)
    }

    private func submitText() {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }

        isTextFocused = false
        isProcessing = true

        Task {
            if useManualCategory {
                try? await captureManager.createManualItem(text: trimmedText, category: manualCategory)
            } else {
                await captureManager.processText(trimmedText)
            }
            await MainActor.run {
                isProcessing = false
                dismiss()
            }
        }
    }
}

// MARK: - Manual Category Button

struct ManualCategoryButton: View {
    let category: Category
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: category.icon)
                    .font(.system(size: 18, weight: .medium))

                Text(category.displayName)
                    .font(ThemeTypography.caption2)
            }
            .foregroundStyle(isSelected ? .white : category.color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                    .fill(isSelected ? category.color : category.color.opacity(0.15))
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    TextCaptureView(captureManager: CaptureManager())
}
