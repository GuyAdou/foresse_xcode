# Journal Cleanup with Apple Foundation Models Framework

## Architecture

The key insight: **don't fight the 3B model with long prompts**. Use `@Generable` structs
to force structured output, and keep instructions minimal. The model is trained specifically
for guided generation — lean into it.

Split into two sessions (two calls) for reliability:
1. **Day Review** — clean prose output
2. **Action Items** — structured extraction

---

## Swift Code

```swift
import FoundationModels

// MARK: - Data Structures

@Generable(description: "A cleaned-up journal entry from a voice memo")
struct DayReview {
    @Guide(description: "The voice memo rewritten as clean paragraphs. Keep the author's own words, slang, and emotion. Just fix grammar and remove filler words.")
    let cleanedEntry: String
}

@Generable(description: "A single task the user plans to do")
struct ActionItem {
    @Guide(description: "Short description of the task")
    let task: String

    @Guide(description: "Time of day if mentioned: morning, afternoon, evening, or specific time. Use 'unspecified' if not mentioned.")
    let time: String

    @Guide(description: "Location if mentioned. Use 'unspecified' if not mentioned.")
    let location: String

    @Guide(description: "Estimated duration if mentioned. Use 'unspecified' if not mentioned.")
    let duration: String
}

@Generable(description: "All tasks extracted from a voice memo")
struct ActionItemList {
    @Guide(description: "Array of tasks the user plans to do tomorrow", .count(1...10))
    let items: [ActionItem]
}


// MARK: - Journal Processor

class JournalProcessor {

    // Session 1: Day Review
    func generateDayReview(from transcript: String) async throws -> DayReview {
        let session = LanguageModelSession(
            instructions: """
            You clean up voice memo transcripts into journal entries.
            Rules:
            - Fix grammar, remove filler words (uh, um, yeah, like)
            - Keep the person's own words, slang, and emotion
            - Do not add opinions or info they did not say
            - Organize into short paragraphs by topic
            """
        )

        let prompt = """
        Clean up this voice memo transcript into a journal entry:

        \(transcript)
        """

        let response = try await session.respond(to: prompt, generating: DayReview.self)
        return response.content
    }

    // Session 2: Action Items
    func extractActionItems(from transcript: String) async throws -> ActionItemList {
        let session = LanguageModelSession(
            instructions: """
            You extract tomorrow's tasks from voice memo transcripts.
            Rules:
            - Only extract tasks the person explicitly said they will do
            - Do not invent tasks
            - Include time, location, and duration only if stated
            """
        )

        let prompt = """
        Extract all tasks this person plans to do tomorrow:

        \(transcript)
        """

        let response = try await session.respond(to: prompt, generating: ActionItemList.self)
        return response.content
    }
}


// MARK: - SwiftUI View (example usage)

import SwiftUI

struct JournalView: View {
    @State private var processor = JournalProcessor()
    @State private var dayReview: DayReview?
    @State private var actionItems: ActionItemList?
    @State private var isLoading = false
    @State private var errorMessage: String?

    let transcript: String // from speech-to-text

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // Day Review Section
                Text("Day Review")
                    .font(.title2).bold()

                if let review = dayReview {
                    Text(review.cleanedEntry)
                        .font(.body)
                } else if isLoading {
                    ProgressView("Cleaning up your entry...")
                }

                Divider()

                // Action Items Section
                Text("Tomorrow's Action Items")
                    .font(.title2).bold()

                if let items = actionItems {
                    ForEach(items.items.indices, id: \.self) { i in
                        let item = items.items[i]
                        HStack(alignment: .top) {
                            Image(systemName: "circle")
                                .font(.caption)
                                .padding(.top, 4)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.task)
                                    .font(.body)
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
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }
                    }
                } else if isLoading {
                    ProgressView("Extracting tasks...")
                }

                if let error = errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.caption)
                }
            }
            .padding()
        }
        .task {
            await processJournal()
        }
    }

    func processJournal() async {
        isLoading = true
        errorMessage = nil

        // Check availability first
        guard SystemLanguageModel.default.availability == .available else {
            errorMessage = "Apple Intelligence is not available on this device."
            isLoading = false
            return
        }

        do {
            // Run both in parallel
            async let reviewTask = processor.generateDayReview(from: transcript)
            async let itemsTask = processor.extractActionItems(from: transcript)

            dayReview = try await reviewTask
            actionItems = try await itemsTask
        } catch {
            errorMessage = "Failed to process: \(error.localizedDescription)"
        }

        isLoading = false
    }
}
```

---

## Why This Works Better Than Raw Prompting

| Problem with raw prompting on 3B | How @Generable solves it |
|---|---|
| Model outputs wrong format | Constrained decoding **guarantees** struct shape |
| Model forgets to include time/location | Each field is generated individually with its own guide |
| Model mixes up day review and action items | Two separate sessions, each with one job |
| Long instructions eat context window | @Guide descriptions are concise per-field hints |
| No few-shot examples fit in context | Property order + guides replace the need for examples |

---

## Performance Tips

1. **Property order matters.** The model generates properties top-to-bottom.
   Put `task` before `time` and `location` so the model knows what it's
   timing/locating.

2. **Keep instructions short.** Every token in `instructions` adds latency.
   The @Guide descriptions do most of the heavy lifting.

3. **Two sessions > one session.** The 3B model handles one focused task
   much better than two tasks at once.

4. **Use `.count(1...10)` on arrays** to prevent the model from generating
   zero items or going overboard.

5. **Use `prewarm()`** if the user is recording a voice memo — start warming
   the model while they're still talking so generation feels instant when
   they finish.

---

## Optional: One-Shot Example for Better Quality

If the day review quality isn't good enough, you can add a one-shot example
using the Prompt builder:

```swift
let exampleInput = "okay so today was solid. got oil change done. uh tomorrow gotta call dentist before 10."
let exampleOutput = DayReview(
    cleanedEntry: "Today was solid. Got the oil change done. Tomorrow I need to call the dentist before 10."
)

let prompt = Prompt {
    "Here is an example of how to clean up a transcript:"
    "Input: \(exampleInput)"
    "Output: \(exampleOutput)"
    "Now clean up this transcript:"
    "\(transcript)"
}

let response = try await session.respond(to: prompt, generating: DayReview.self)
```

Only add this if the base output isn't good enough — it costs tokens and latency.
