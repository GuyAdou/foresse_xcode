import Foundation
import SwiftData

@Model
class LessonEntry {
    var id: UUID
    var category: String
    var lesson: String
    var createdAt: Date

    init(category: String = "Other", lesson: String) {
        self.id = UUID()
        self.category = category
        self.lesson = lesson
        self.createdAt = Date()
    }
}

// MARK: - Default lessons

let defaultCategories = [
    "Airbnb & Hotels",
    "Traveling",
    "Appointments",
    "Paperwork",
    "Prioritization",
    "Study / Work",
    "Other"
]

let defaultLessons: [(category: String, lesson: String)] = [
    // Airbnb & Hotels
    ("Airbnb & Hotels", "Always take the room you can cancel for a full refund and book it if you like it to save the spot. You can always cancel if you find something better."),

    // Traveling
    ("Traveling", "Before a road trip, fully consult the weather for the entire route to confirm it's drivable. Applies to any trip, even air travel."),
    ("Traveling", "When thinking about taking an Airbnb, book the Airbnb before the plane tickets. Airbnbs have higher residual cost and good ones go fast."),
    ("Traveling", "When I have a trip coming up by plane or road, remind me two weeks in advance so I can plan."),
    ("Traveling", "If I explicitly say I'm taking public transportation, be at my boarding or departure point at least 10 minutes beforehand."),
    ("Traveling", "When traveling with family, save the family budget in a separate account like Apple Cash."),
    ("Traveling", "Traveling to NY: always land in NJ, stay in Hoboken, use only one phone to pay for the subway fare to get the weekly discount."),
    ("Traveling", "Always have an external battery in your backpack when traveling."),

    // Appointments
    ("Appointments", "Right after a service or medical appointment, book the next one on the spot. Applies to places like the barber or doctor. Reason: missed the window to book a cheap appointment because of not doing it immediately."),
    ("Appointments", "Be at appointments and meetings 15 minutes in advance. For big social events like concerts, arrive 1 hour before your decided start time. Calculate travel time plus buffer, and be fully dressed 1 hour before planned departure. Not applicable for errands. Finding location, parking, and bathrooms takes time — unexpected delays are inevitable. Arriving exactly on time is already late."),

    // Paperwork
    ("Paperwork", "When filling out paperwork, break it into two sessions: a 20-minute prep session to gather all documents and information needed, then the actual activity. ONLY mention this when the task explicitly states filling out a document."),

    // Prioritization
    ("Prioritization", "Do not schedule errands, shopping, or administrative tasks before 9:00 AM. Morning is peak mental state for high-impact work, not errands."),
    ("Prioritization", "Errands include: grocery shopping, buying supplies, post office, pharmacy visits, general shopping or returns, administrative paperwork (bank, etc.)."),

    // Other
    ("Other", "Before a serious discussion with a family member, pray for God's guidance. ONLY mention this when the task explicitly states 'Talk to' someone."),

    // Study / Work
    ("Study / Work", "No more studying at home past 12 PM. Go outside to dial in focus — force it from the location."),
]
