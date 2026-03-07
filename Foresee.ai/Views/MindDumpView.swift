import SwiftUI

enum InputMode {
    case typing
    case recording
}

struct MindDumpView: View {
    @Binding var mindDump: String
    let onNext: () -> Void

    @State private var inputMode: InputMode = .typing
    @State private var speechService = SpeechRecognitionService()
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Mind Dump")
                    .font(.largeTitle.bold())
                Text("What's on your mind right now?")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            // Mode picker
            Picker("Input mode", selection: $inputMode) {
                Label("Type", systemImage: "keyboard").tag(InputMode.typing)
                Label("Record", systemImage: "mic").tag(InputMode.recording)
            }
            .pickerStyle(.segmented)

            if inputMode == .typing {
                typingInput
            } else {
                RecordingView(
                    service: speechService,
                    onDone: { transcript in
                        mindDump = transcript
                        inputMode = .typing
                    },
                    onCancel: {
                        speechService.stopRecording()
                        inputMode = .typing
                    }
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if inputMode == .typing {
                Button(action: onNext) {
                    Text("Structure my day →")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(canProceed ? Color.accentColor : Color.secondary)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(!canProceed)
            }
        }
        .padding(24)
        .onAppear { isFocused = true }
        .onChange(of: inputMode) { _, newMode in
            if newMode == .typing {
                speechService.stopRecording()
            }
        }
    }

    private var canProceed: Bool {
        !mindDump.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var typingInput: some View {
        ZStack(alignment: .topLeading) {
            TextEditor(text: $mindDump)
                .focused($isFocused)
                .font(.body)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(12)
                .background(.background.secondary)
                .clipShape(RoundedRectangle(cornerRadius: 12))

            if mindDump.isEmpty {
                Text("Start typing...")
                    .foregroundStyle(.tertiary)
                    .padding(16)
                    .allowsHitTesting(false)
            }
        }
    }
}
