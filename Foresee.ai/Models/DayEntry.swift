import Foundation

struct DayEntry: Identifiable, Codable, Hashable {
    var id = UUID()
    var date: Date
    var transcript: String
    var createdAt = Date()
}
