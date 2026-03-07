import SwiftUI
import SwiftData

struct InsightsView: View {
    let tasks: [ActionItem]
    @Query(sort: \LessonEntry.createdAt, order: .reverse) private var lessons: [LessonEntry]
    @Environment(\.dismiss) private var dismiss

    @State private var insights: [TaskInsight] = []
    @State private var isLoading = true
    @State private var errorMessage: String? = nil

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Task Insights")
                        .font(.title2.bold())
                    Text("Based on your lessons learned")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent)
            }
            .padding()

            Divider()

            if isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Connecting tasks to your lessons…")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            } else if let error = errorMessage {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundStyle(.orange)
                    Text(error)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()

            } else if lessons.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "lightbulb")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("No lessons learned yet.")
                        .font(.subheadline.bold())
                    Text("Add lessons in the Lessons Learned tab and they'll be referenced here.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()

            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        ForEach(insights.indices, id: \.self) { i in
                            insightRow(insights[i])
                        }
                    }
                    .padding()
                }
            }
        }
        .frame(minWidth: 500, minHeight: 400)
        .task { await load() }
    }

    // MARK: - Row

    @ViewBuilder
    private func insightRow(_ insight: TaskInsight) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: insight.note.isEmpty ? "circle" : "lightbulb.fill")
                    .foregroundStyle(insight.note.isEmpty ? Color.secondary : Color.yellow)
                    .font(.body)
                    .padding(.top, 2)

                VStack(alignment: .leading, spacing: 6) {
                    Text(insight.task)
                        .font(.body.bold())

                    if !insight.note.isEmpty {
                        Text(insight.note)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(10)
                            .background(Color.yellow.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.yellow.opacity(0.2))
                            )
                    }
                }
            }
        }
        .padding(12)
        .background(Color(NSColor.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Load

    private func load() async {
        guard !lessons.isEmpty else {
            isLoading = false
            return
        }

        do {
            let taskStrings = tasks.map { $0.task }
            let lessonStrings = lessons.map { $0.lesson }
            let result = try await AppleIntelligenceService.shared.generateInsights(
                tasks: taskStrings,
                lessons: lessonStrings
            )
            insights = result.insights
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
