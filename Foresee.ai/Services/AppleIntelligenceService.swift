import Foundation
import FoundationModels

// MARK: - Progress

enum ReviewProgress {
    case cleaning
    case structuring
    case done
}

// MARK: - Generable types

@Generable(description: "A summary of a voice memo journal entry that preserves the author's voice")
struct DayReview {
    @Guide(description: "A 3 to 10 sentence summary written in first person. Cover the main points. Preserve the author's tone, emotion, and personality — sound like them, not like an assistant. Spiritual, religious, and emotional expressions are identity markers and must be kept. Do not invent details.")
    var cleanedEntry: String
}

@Generable(description: "A single task the user plans to do")
struct ActionItem {
    @Guide(description: "Short description of the task")
    var task: String

    @Guide(description: "Time of day if mentioned: morning, afternoon, evening, or specific time. Use 'unspecified' if not mentioned.")
    var time: String

    @Guide(description: "Location if mentioned. Use 'unspecified' if not mentioned.")
    var location: String

    @Guide(description: "Estimated duration if mentioned. Use 'unspecified' if not mentioned.")
    var duration: String
}

@Generable(description: "All tasks extracted from a voice memo")
struct ActionItemList {
    @Guide(description: "Array of tasks the user plans to do tomorrow", .count(1...10))
    var items: [ActionItem]
}

// MARK: - Task Insights

@Generable(description: "A coaching note linking a task to a relevant lesson learned")
struct TaskInsight {
    @Guide(description: "The task exactly as stated by the user")
    var task: String

    @Guide(description: "A one or two sentence note connecting this task to a relevant lesson learned. Empty string if no lesson applies.")
    var note: String
}

@Generable(description: "Coaching notes for a list of tasks, referencing lessons learned")
struct TaskInsightList {
    @Guide(description: "One entry per task. Always the same count as the input tasks.")
    var insights: [TaskInsight]
}

// MARK: - Result

struct JournalResult {
    let review: DayReview
    let actions: ActionItemList
}

struct ReviewResult {
    let cleanedInput: String
    let review: String
}

// MARK: - Errors

enum AppleIntelligenceError: LocalizedError {
    case unavailable
    case generationFailed(String)

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "Apple Intelligence is not available. Enable it in System Settings → Apple Intelligence & Siri."
        case .generationFailed(let reason):
            return "Generation failed: \(reason)"
        }
    }
}

// MARK: - Processor

actor AppleIntelligenceService {
    static let shared = AppleIntelligenceService()

    func isAvailable() -> Bool {
        SystemLanguageModel.default.isAvailable
    }

    // Run both sessions in parallel — total time ≈ max(review, actions)
    func process(
        transcript: String,
        reviewInstructions: String,
        actionsInstructions: String
    ) async throws -> JournalResult {
        guard isAvailable() else { throw AppleIntelligenceError.unavailable }

        async let reviewTask = generateDayReview(
            from: transcript,
            instructions: reviewInstructions
        )
        async let actionsTask = extractActionItems(
            from: transcript,
            instructions: actionsInstructions
        )

        let (review, actions) = try await (reviewTask, actionsTask)
        return JournalResult(review: review, actions: actions)
    }

    // MARK: - Session 1: Day Review

    func generateDayReview(from transcript: String, instructions: String) async throws -> DayReview {
        let session = LanguageModelSession(instructions: instructions)
        let response = try await session.respond(
            to: "Clean up this voice memo into a journal entry:\n\n\(transcript)",
            generating: DayReview.self
        )
        return response.content
    }

    // MARK: - Night Review with Progress

    func generateReview(
        from transcript: String,
        onProgress: @escaping (ReviewProgress) -> Void
    ) async throws -> ReviewResult {
        guard isAvailable() else { throw AppleIntelligenceError.unavailable }

        // Step 1: Clean the input
        onProgress(.cleaning)
        let cleanedReview = try await generateDayReview(
            from: transcript,
            instructions: "Summarize this voice memo into clear, readable paragraphs. Keep the author's voice and emotion intact."
        )

        // Step 2: Structure the review
        onProgress(.structuring)
        let structuredSession = LanguageModelSession(
            instructions: "Create a structured day review from the cleaned journal entry. Include sections for highlights, challenges, and reflections."
        )
        let structuredResponse = try await structuredSession.respond(
            to: "Create a structured review:\n\n\(cleanedReview.cleanedEntry)",
            generating: DayReview.self
        )

        onProgress(.done)

        return ReviewResult(
            cleanedInput: cleanedReview.cleanedEntry,
            review: structuredResponse.content.cleanedEntry
        )
    }

    // MARK: - Session 3: Task Insights from Lessons

    func generateInsights(tasks: [String], lessons: [String]) async throws -> TaskInsightList {
        guard isAvailable() else { throw AppleIntelligenceError.unavailable }
        guard !lessons.isEmpty else {
            let empty = tasks.map { TaskInsight(task: $0, note: "") }
            return TaskInsightList(insights: empty)
        }

        let lessonBlock = lessons.enumerated()
            .map { "\($0.offset + 1). \($0.element)" }
            .joined(separator: "\n")

        let taskBlock = tasks.enumerated()
            .map { "\($0.offset + 1). \($0.element)" }
            .joined(separator: "\n")

        let session = LanguageModelSession(instructions: """
            You are a coaching assistant. For each task, check if any lesson learned is directly relevant. \
            If yes, write a short note (1-2 sentences) connecting the lesson to the task. \
            If no lesson is relevant, leave the note empty. Never invent connections.
            """)

        let response = try await session.respond(
            to: "Lessons learned:\n\(lessonBlock)\n\nTasks:\n\(taskBlock)",
            generating: TaskInsightList.self
        )
        return response.content
    }

    // MARK: - Session 2: Action Items

    func extractActionItems(from transcript: String, instructions: String) async throws -> ActionItemList {
        let session = LanguageModelSession(instructions: instructions)
        let response = try await session.respond(
            to: "Extract all tasks this person plans to do tomorrow:\n\n\(transcript)",
            generating: ActionItemList.self
        )
        return response.content
    }
}
