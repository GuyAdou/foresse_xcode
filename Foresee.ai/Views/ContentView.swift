import SwiftUI
import SwiftData

struct ContentView: View {
    @Query(sort: \NightReviewEntry.createdAt, order: .reverse) private var entries: [NightReviewEntry]
    @State private var showingFlow = false

    var body: some View {
        NavigationStack {
            Group {
                if entries.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("Night Review")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingFlow = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingFlow) {
                NightReviewFlow()
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "moon.stars")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            Text("No reviews yet")
                .font(.title2.bold())
            Text("Tap + to start your first night review")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Start Night Review") {
                showingFlow = true
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var list: some View {
        List(entries) { entry in
            NavigationLink(destination: EntryDetailView(entry: entry)) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                        .font(.headline)
                    Text(entry.structuredReview.isEmpty ? entry.mindDump : entry.structuredReview)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .padding(.vertical, 4)
            }
        }
    }
}
