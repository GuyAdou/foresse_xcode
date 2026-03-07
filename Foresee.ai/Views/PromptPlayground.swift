import SwiftUI
import FoundationModels

struct PromptPlayground: View {

    // ── Editable instructions ──
    @State private var reviewInstructions: String = """
        You are a journal summarizer. Write a 3 to 10 sentence summary of the voice memo.
        - Cover only the main points the person mentioned
        - Write in first person (I...)
        - Preserve the author's tone, emotion, and personality — sound like them, not like an assistant
        - Keep their slang and emotional language where it matters
        - Treat spiritual, religious, and emotional expressions as important identity markers — always include them, never drop them as filler
        - Do not add details, opinions, or advice not in the original
        """

    @State private var actionsInstructions: String = """
        You extract tomorrow's tasks from voice memo transcripts.
        Rules:
        - Only extract tasks the person explicitly said they will do
        - Do not invent tasks
        - Include time, location, and duration only if stated
        """

    // ── Input ──
    @State private var input: String = ""

    // ── Output ──
    @State private var review: DayReview? = nil
    @State private var showInsights = false
    @State private var actions: ActionItemList? = nil
    @State private var isRunning = false
    @State private var elapsedTime: Double = 0
    @State private var timer: Timer? = nil
    @State private var errorMessage: String? = nil

    var body: some View {
        HSplitView {
            leftPanel.frame(minWidth: 300, idealWidth: 380, maxWidth: 480)
            rightPanel.frame(minWidth: 360, maxWidth: .infinity)
        }
        .frame(minWidth: 800, minHeight: 600)
        .navigationTitle("Prompt Playground")
    }

    // MARK: - Left Panel

    private var leftPanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                label("Session 1 — Day Review Instructions")
                editor($reviewInstructions, minHeight: 120)

                label("Session 2 — Action Items Instructions")
                editor($actionsInstructions, minHeight: 100)

                Divider()

                label("Input Transcript")
                ZStack(alignment: .topLeading) {
                    editor($input, minHeight: 140)
                    if input.isEmpty {
                        Text("Paste your transcript here…")
                            .foregroundStyle(.tertiary)
                            .font(.system(.caption, design: .monospaced))
                            .padding(10)
                            .allowsHitTesting(false)
                    }
                }

                Button(action: run) {
                    HStack(spacing: 8) {
                        if isRunning {
                            ProgressView().controlSize(.small)
                            Text("Running in parallel…  \(String(format: "%.1f", elapsedTime))s")
                        } else {
                            Image(systemName: "play.fill")
                            Text("Run (parallel)")
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .disabled(isRunning || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let err = errorMessage {
                    Text(err)
                        .font(.caption).foregroundStyle(.red)
                        .padding(8)
                        .background(Color.red.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding()
        }
    }

    // MARK: - Right Panel

    private var rightPanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if review == nil && actions == nil && !isRunning {
                    Text("Both sessions run in parallel.\nOutput appears here when done.")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(40)
                } else {
                    // Day Review
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Day Review").font(.headline)
                            Spacer()
                            if let r = review {
                                Button("Copy") { copyToClipboard(r.cleanedEntry) }
                                    .buttonStyle(.bordered).controlSize(.small)
                            }
                            statusBadge(done: review != nil)
                        }
                        if let r = review {
                            Text(r.cleanedEntry)
                                .font(.body)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .textSelection(.enabled)
                                .padding(10)
                                .background(Color(NSColor.controlBackgroundColor))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        } else {
                            loadingBlock("Session 1 running…")
                        }
                    }

                    Divider()

                    // Action Items
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Action Items").font(.headline)
                            Spacer()
                            statusBadge(done: actions != nil)
                        }
                        if let a = actions {
                            if a.items.isEmpty {
                                Text("No action items found.")
                                    .font(.caption).foregroundStyle(.secondary)
                            } else {
                                VStack(alignment: .leading, spacing: 10) {
                                    ForEach(a.items.indices, id: \.self) { i in
                                        actionRow(a.items[i])
                                    }
                                }
                                .padding(10)
                                .background(Color(NSColor.controlBackgroundColor))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        } else {
                            loadingBlock("Session 2 running…")
                        }
                    }

                    // Confirm — visible when both sessions are done
                    if review != nil, let a = actions, !a.items.isEmpty {
                        Button {
                            showInsights = true
                        } label: {
                            Label("Confirm & Get Insights", systemImage: "lightbulb.fill")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                        .padding(.top, 4)
                    }
                }
            }
            .padding()
        }
        .background(Color(NSColor.windowBackgroundColor).opacity(0.5))
        .sheet(isPresented: $showInsights) {
            if let a = actions {
                InsightsView(tasks: a.items)
            }
        }
    }

    // MARK: - Row

    @ViewBuilder
    private func actionRow(_ item: ActionItem) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "circle")
                .font(.caption).foregroundStyle(.secondary)
                .padding(.top, 3)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.task).font(.body)
                HStack(spacing: 12) {
                    if item.time != "unspecified" {
                        Label(item.time, systemImage: "clock")
                    }
                    if item.location != "unspecified" {
                        Label(item.location, systemImage: "mappin")
                    }
                    if item.duration != "unspecified" {
                        Label(item.duration, systemImage: "timer")
                    }
                }
                .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Helpers

    @ViewBuilder
    private func label(_ text: String) -> some View {
        Text(text)
            .font(.caption.bold()).foregroundStyle(.secondary).textCase(.uppercase)
    }

    @ViewBuilder
    private func editor(_ binding: Binding<String>, minHeight: CGFloat) -> some View {
        TextEditor(text: binding)
            .font(.system(.caption, design: .monospaced))
            .frame(minHeight: minHeight)
            .padding(6)
            .background(Color(NSColor.controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.2)))
    }

    @ViewBuilder
    private func loadingBlock(_ label: String) -> some View {
        HStack(spacing: 8) {
            ProgressView().controlSize(.small)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(NSColor.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    @ViewBuilder
    private func statusBadge(done: Bool) -> some View {
        if isRunning || done {
            Text(done ? "Done" : "Running")
                .font(.caption2.bold())
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(done ? Color.green.opacity(0.15) : Color.orange.opacity(0.15))
                .foregroundStyle(done ? .green : .orange)
                .clipShape(Capsule())
        }
    }

    // MARK: - Run

    private func run() {
        guard !isRunning else { return }
        review = nil
        actions = nil
        errorMessage = nil
        isRunning = true
        elapsedTime = 0

        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            Task { @MainActor in elapsedTime += 0.1 }
        }

        Task {
            defer {
                timer?.invalidate(); timer = nil
                isRunning = false
            }

            guard SystemLanguageModel.default.isAvailable else {
                errorMessage = "Apple Intelligence unavailable. Enable it in System Settings → Apple Intelligence & Siri."
                return
            }

            do {
                // Both sessions fire simultaneously
                async let reviewTask = AppleIntelligenceService.shared.generateDayReview(
                    from: input,
                    instructions: reviewInstructions
                )
                async let actionsTask = AppleIntelligenceService.shared.extractActionItems(
                    from: input,
                    instructions: actionsInstructions
                )

                // Show each result as soon as it finishes (whichever is first)
                let (r, a) = try await (reviewTask, actionsTask)
                review = r
                actions = a

            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}

#Preview {
    PromptPlayground()
}
