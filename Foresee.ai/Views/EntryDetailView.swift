import SwiftUI

struct EntryDetailView: View {
    @Bindable var entry: NightReviewEntry

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Day Review")
                        .font(.title2.bold())
                    Text(entry.date.formatted(date: .long, time: .omitted))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if !entry.structuredReview.isEmpty {
                    Text(entry.structuredReview)
                        .font(.body)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Original Mind Dump")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    Text(entry.mindDump)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(24)
        }
    }
}
