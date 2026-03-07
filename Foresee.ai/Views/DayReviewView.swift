import SwiftUI

struct DayReviewView: View {
    let cleanedInput: String
    @Binding var review: String
    let isLoading: Bool
    let progressLabel: String
    let error: String?
    let onSave: () -> Void
    let onBack: () -> Void

    @State private var showCleanedInput = false

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Day Review")
                    .font(.largeTitle.bold())
                Text("Here's your structured review — edit freely")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .controlSize(.large)
                    Text(progressLabel)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            } else if let error {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 40))
                        .foregroundStyle(.orange)
                    Text(error)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Text("You can write your notes manually below.")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity)
                .padding()

                editableReview

            } else {
                // Collapsible cleaned transcript for reference
                if !cleanedInput.isEmpty {
                    DisclosureGroup(
                        isExpanded: $showCleanedInput,
                        content: {
                            Text(cleanedInput)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 8)
                        },
                        label: {
                            Label("Cleaned transcript", systemImage: "wand.and.stars")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    )
                }

                editableReview
            }

            if !isLoading {
                HStack(spacing: 12) {
                    Button(action: onBack) {
                        Text("← Back")
                            .font(.subheadline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(.background.secondary)
                            .foregroundStyle(.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button(action: onSave) {
                        Text("Save")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.accentColor)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
        }
        .padding(24)
    }

    private var editableReview: some View {
        TextEditor(text: $review)
            .font(.body.monospaced())
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(12)
            .background(.background.secondary)
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
