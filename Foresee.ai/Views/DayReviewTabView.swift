import SwiftUI

struct DayReviewTabView: View {
    @EnvironmentObject private var store: DayEntryStore
    @State private var speech = SpeechRecognitionService()
    @State private var selectedEntry: DayEntry? = nil

    var body: some View {
        HSplitView {
            // Left: entry list
            entryList
                .frame(minWidth: 220, idealWidth: 260, maxWidth: 320)

            // Right: detail or recording area
            if let entry = selectedEntry {
                EntryDetail(entry: entry)
            } else {
                recordingPanel
            }
        }
        .navigationTitle("Day Review")
    }

    // MARK: - Entry list

    private var entryList: some View {
        VStack(spacing: 0) {
            if store.entries.isEmpty {
                Spacer()
                Text("No entries yet")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                List(store.entries, selection: $selectedEntry) { entry in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.subheadline.bold())
                        Text(entry.transcript)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    .padding(.vertical, 4)
                    .tag(entry)
                    .contextMenu {
                        Button("Delete", role: .destructive) {
                            if selectedEntry?.id == entry.id { selectedEntry = nil }
                            store.delete(id: entry.id)
                        }
                    }
                }
                .listStyle(.sidebar)
            }

            Divider()

            // Record button at the bottom of the list
            recordButton
                .padding(16)
        }
    }

    // MARK: - Record button

    private var recordButton: some View {
        Button {
            Task {
                if speech.recordingState == .recording {
                    // Capture before stopRecording clears the recognition task
                    let transcript = speech.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
                    speech.stopRecording()
                    if !transcript.isEmpty {
                        store.save(transcript: transcript)
                        speech.transcript = ""
                    }
                } else {
                    selectedEntry = nil
                    speech.transcript = ""
                    await speech.startRecording()
                }
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: speech.recordingState == .recording ? "stop.circle.fill" : "mic.circle.fill")
                    .font(.system(size: 20))
                Text(speech.recordingState == .recording ? "Stop" : "New Recording")
                    .font(.subheadline.bold())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(speech.recordingState == .recording ? Color.red : Color.accentColor)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .disabled(speech.recordingState == .stopping)
    }

    // MARK: - Recording panel (right side while recording)

    private var recordingPanel: some View {
        VStack(spacing: 24) {
            Spacer()

            if speech.recordingState == .recording {
                VStack(spacing: 16) {
                    Image(systemName: "waveform")
                        .font(.system(size: 48))
                        .foregroundStyle(.red)
                        .symbolEffect(.variableColor.iterative)

                    Text("Listening…")
                        .font(.title3)
                        .foregroundStyle(.secondary)

                    if !speech.transcript.isEmpty {
                        ScrollView {
                            Text(speech.transcript)
                                .font(.body)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                        }
                        .frame(maxHeight: 200)
                        .background(.background.secondary)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal, 32)
                    }
                }
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "mic.circle")
                        .font(.system(size: 64))
                        .foregroundStyle(.secondary)
                    Text("Tap 'New Recording' to start")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            if let err = speech.error {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Entry Detail

struct EntryDetail: View {
    let entry: DayEntry

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(entry.date.formatted(date: .complete, time: .shortened))
                    .font(.headline)
                    .foregroundStyle(.secondary)

                Text(entry.transcript)
                    .font(.body)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
