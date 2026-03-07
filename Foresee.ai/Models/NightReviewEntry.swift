import Foundation
import SwiftData

@Model
final class NightReviewEntry {
    var id: UUID
    var date: Date
    var mindDump: String
    var structuredReview: String
    var createdAt: Date

    init(date: Date = .now, mindDump: String = "", structuredReview: String = "") {
        self.id = UUID()
        self.date = date
        self.mindDump = mindDump
        self.structuredReview = structuredReview
        self.createdAt = .now
    }
}
