import SwiftUI
import SwiftData

struct LessonsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \LessonEntry.category) private var lessons: [LessonEntry]

    @State private var newLesson: String = ""
    @State private var selectedCategory: String = "Other"
    @FocusState private var inputFocused: Bool

    private var grouped: [(category: String, entries: [LessonEntry])] {
        let dict = Dictionary(grouping: lessons, by: \.category)
        // Known categories in order, plus any unknown ones at the end
        let knownCategories = defaultCategories.filter { dict[$0] != nil }
        let unknownCategories = dict.keys.filter { !defaultCategories.contains($0) }.sorted()
        return (knownCategories + unknownCategories).compactMap { cat in
            guard let entries = dict[cat], !entries.isEmpty else { return nil }
            return (category: cat, entries: entries.sorted { $0.createdAt < $1.createdAt })
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Add bar
            HStack(spacing: 8) {
                Picker("", selection: $selectedCategory) {
                    ForEach(defaultCategories, id: \.self) { Text($0).tag($0) }
                }
                .frame(width: 180)

                TextField("New lesson…", text: $newLesson)
                    .textFieldStyle(.roundedBorder)
                    .focused($inputFocused)
                    .onSubmit { save() }

                Button("Add", action: save)
                    .buttonStyle(.borderedProminent)
                    .disabled(newLesson.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()

            Divider()

            if lessons.isEmpty {
                ContentUnavailableView(
                    "No lessons yet",
                    systemImage: "lightbulb",
                    description: Text("Add your first lesson above.")
                )
            } else {
                List {
                    ForEach(grouped, id: \.category) { group in
                        Section(header: Text(group.category).font(.caption.bold()).foregroundStyle(.secondary)) {
                            ForEach(group.entries) { entry in
                                Text(entry.lesson)
                                    .font(.body)
                                    .padding(.vertical, 4)
                            }
                            .onDelete { offsets in delete(offsets, in: group.entries) }
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle("Lessons Learned")
        .task {
            let count = (try? modelContext.fetchCount(FetchDescriptor<LessonEntry>())) ?? 0
            if count == 0 { seedDefaults() }
        }
        .onAppear { inputFocused = true }
    }

    private func save() {
        let text = newLesson.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        modelContext.insert(LessonEntry(category: selectedCategory, lesson: text))
        newLesson = ""
        inputFocused = true
    }

    private func delete(_ offsets: IndexSet, in entries: [LessonEntry]) {
        for i in offsets { modelContext.delete(entries[i]) }
    }

    private func seedDefaults() {
        for (category, lesson) in defaultLessons {
            modelContext.insert(LessonEntry(category: category, lesson: lesson))
        }
    }
}
