import SwiftUI

struct RecordingView: View {
    @Bindable var service: SpeechRecognitionService
    let onDone: (String) -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Status
            VStack(spacing: 8) {
                Text(statusTitle)
                    .font(.title2.bold())
                Text(statusSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            // Live transcript
            if !service.transcript.isEmpty {
                ScrollView {
                    Text(service.transcript)
                        .font(.body)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
                .frame(maxHeight: 200)
                .background(.background.secondary)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 24)
            }

            // Error
            if let error = service.error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Spacer()

            // Record button
            Button(action: toggleRecording) {
                ZStack {
                    Circle()
                        .fill(service.recordingState == .recording ? Color.red : Color.accentColor)
                        .frame(width: 80, height: 80)

                    if service.recordingState == .recording {
                        // Pulsing animation
                        Circle()
                            .stroke(Color.red.opacity(0.3), lineWidth: 2)
                            .frame(width: 100, height: 100)
                            .scaleEffect(1.2)
                            .animation(.easeInOut(duration: 1).repeatForever(), value: service.recordingState)

                        RoundedRectangle(cornerRadius: 4)
                            .fill(.white)
                            .frame(width: 24, height: 24)
                    } else {
                        Image(systemName: "mic.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(.white)
                    }
                }
            }

            // Action buttons
            HStack(spacing: 16) {
                Button("Cancel", action: onCancel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if !service.transcript.isEmpty && service.recordingState == .idle {
                    Button("Use Transcript") {
                        onDone(service.transcript)
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(.tint)
                }
            }

            Spacer()
        }
        .padding(.bottom, 40)
    }

    private var statusTitle: String {
        switch service.recordingState {
        case .idle where !service.transcript.isEmpty:
            return "Recording complete"
        case .idle:
            return "Tap to record"
        case .recording:
            return "Listening..."
        case .stopping:
            return "Processing..."
        }
    }

    private var statusSubtitle: String {
        switch service.recordingState {
        case .idle where !service.transcript.isEmpty:
            return "Tap 'Use Transcript' or record again"
        case .idle:
            return "Speak your mind dump freely"
        case .recording:
            return "Tap again to stop"
        case .stopping:
            return "Finishing transcription..."
        }
    }

    private func toggleRecording() {
        Task {
            if service.recordingState == .recording {
                service.stopRecording()
            } else {
                service.transcript = ""
                await service.startRecording()
            }
        }
    }
}
