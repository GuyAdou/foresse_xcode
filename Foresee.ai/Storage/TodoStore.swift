import Foundation
import Combine

class TodoStore: ObservableObject {
    @Published var items: [TodoItem] = []

    private let fileURL: URL

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = support.appendingPathComponent("Foresee", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("todos.json")
        load()
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        items = (try? decoder.decode([TodoItem].self, from: data)) ?? []
    }

    private func persist() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        guard let data = try? encoder.encode(items) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    // MARK: - Todos

    func add(title: String) {
        items.append(TodoItem(title: title))
        persist()
    }

    func updateTitle(_ title: String, id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        items[i].title = title
        persist()
    }

    func updateDueDate(_ date: Date?, id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        items[i].dueDate = date
        persist()
    }

    func updateCategory(_ category: String, id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        items[i].category = category
        persist()
    }

    func complete(id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        items[i].isCompleted = true
        items[i].completedAt = Date()
        for si in items[i].subtasks.indices {
            items[i].subtasks[si].isCompleted = true
        }
        persist()
    }

    func delete(id: UUID) {
        items.removeAll { $0.id == id }
        persist()
    }

    // MARK: - Subtasks

    func addSubtask(title: String, to parentId: UUID) {
        guard let i = items.firstIndex(where: { $0.id == parentId }) else { return }
        items[i].subtasks.append(SubTask(title: title))
        persist()
    }

    func updateSubtaskTitle(_ title: String, subtaskId: UUID, parentId: UUID) {
        guard let i = items.firstIndex(where: { $0.id == parentId }),
              let si = items[i].subtasks.firstIndex(where: { $0.id == subtaskId }) else { return }
        items[i].subtasks[si].title = title
        persist()
    }

    func completeSubtask(subtaskId: UUID, parentId: UUID) {
        guard let i = items.firstIndex(where: { $0.id == parentId }),
              let si = items[i].subtasks.firstIndex(where: { $0.id == subtaskId }) else { return }
        items[i].subtasks[si].isCompleted = true
        persist()
    }
}
