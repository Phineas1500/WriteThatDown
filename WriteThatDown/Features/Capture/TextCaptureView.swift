import SwiftUI

struct TextCaptureView: View {
    @Environment(\.dismiss) private var dismiss

    @ObservedObject var captureManager: CaptureManager

    @State private var text = ""
    @State private var useManualCategory = false
    @State private var manualCategory: Category = .note
    @FocusState private var isTextFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                TextEditor(text: $text)
                    .focused($isTextFocused)
                    .frame(minHeight: 150)
                    .padding(8)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("What's on your mind?")
                                .foregroundStyle(.tertiary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 16)
                                .allowsHitTesting(false)
                        }
                    }

                Toggle("Set category manually", isOn: $useManualCategory)

                if useManualCategory {
                    Picker("Category", selection: $manualCategory) {
                        ForEach(Category.allCases) { category in
                            Label(category.displayName, systemImage: category.icon)
                                .tag(category)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Spacer()

                Button {
                    submitText()
                } label: {
                    Text(useManualCategory ? "Save" : "Analyze & Save")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
            .navigationTitle("Type Thought")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                isTextFocused = true
            }
        }
    }

    private func submitText() {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }

        Task {
            if useManualCategory {
                try? await captureManager.createManualItem(text: trimmedText, category: manualCategory)
            } else {
                await captureManager.processText(trimmedText)
            }
            dismiss()
        }
    }
}

#Preview {
    TextCaptureView(captureManager: CaptureManager())
}
