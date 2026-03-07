import Foundation

struct SubTask: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var isCompleted = false
    var createdAt = Date()
}

struct TodoItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var isCompleted = false
    var dueDate: Date?
    var category = "Task"
    var subtasks: [SubTask] = []
    var createdAt = Date()
    var completedAt: Date?
}
