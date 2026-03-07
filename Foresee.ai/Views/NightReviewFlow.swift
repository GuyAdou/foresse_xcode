import SwiftUI
import SwiftData

enum FlowStep {
    case mindDump
    case dayReview
}

struct NightReviewFlow: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var step: FlowStep = .mindDump
    @State private var mindDump: String = ""
    @State private var cleanedInput: String = ""
    @State private var structuredReview: String = ""
    @State private var isLoading: Bool = false
    @State private var progress: ReviewProgress = .cleaning
    @State private var error: String? = nil

    var body: some View {
        NavigationStack {
            Group {
                switch step {
                case .mindDump:
                    MindDumpView(mindDump: $mindDump, onNext: goToReview)
                case .dayReview:
                    DayReviewView(
                        cleanedInput: cleanedInput,
                        review: $structuredReview,
                        isLoading: isLoading,
                        progressLabel: progressLabel,
                        error: error,
                        onSave: save,
                        onBack: { step = .mindDump }
                    )
                }
            }
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .principal) {
                    stepIndicator
                }
            }
        }
    }

    private var stepIndicator: some View {
        HStack(spacing: 8) {
            ForEach(0..<2) { index in
                let isCurrent = (index == 0 && step == .mindDump) || (index == 1 && step == .dayReview)
                let isPast = index == 0 && step == .dayReview
                Circle()
                    .fill(isCurrent ? Color.accentColor : isPast ? Color.green : Color.secondary.opacity(0.3))
                    .frame(width: 8, height: 8)
            }
        }
    }

    private var progressLabel: String {
        switch progress {
        case .cleaning:    return "Step 1/2 — Cleaning transcript..."
        case .structuring: return "Step 2/2 — Structuring your day review..."
        case .done:        return ""
        }
    }

    private func goToReview() {
        step = .dayReview
        isLoading = true
        error = nil
        cleanedInput = ""
        structuredReview = ""

        Task {
            do {
                let result = try await AppleIntelligenceService.shared.generateReview(
                    from: mindDump,
                    onProgress: { p in
                        Task { @MainActor in self.progress = p }
                    }
                )
                await MainActor.run {
                    cleanedInput = result.cleanedInput
                    structuredReview = result.review
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.error = error.localizedDescription
                    isLoading = false
                }
            }
        }
    }

    private func save() {
        let entry = NightReviewEntry(
            date: .now,
            mindDump: mindDump,
            structuredReview: structuredReview
        )
        modelContext.insert(entry)
        dismiss()
    }
}
