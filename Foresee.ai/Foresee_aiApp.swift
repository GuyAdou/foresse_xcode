import SwiftUI
import SwiftData

enum AppPage: String, CaseIterable, Identifiable {
    case dayReview  = "Day Review"
    case todos      = "Todos"
    case playground = "Prompt Playground"
    case lessons    = "Lessons Learned"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .dayReview:  return "mic.circle"
        case .todos:      return "checkmark.circle"
        case .playground: return "play.circle"
        case .lessons:    return "lightbulb"
        }
    }
}

@main
struct Foresee_aiApp: App {
    @State private var selectedPage: AppPage = .dayReview
    @StateObject private var todoStore = TodoStore()
    @StateObject private var dayEntryStore = DayEntryStore()

    var body: some Scene {
        WindowGroup {
            NavigationSplitView {
                List(AppPage.allCases, selection: $selectedPage) { page in
                    Label(page.rawValue, systemImage: page.icon)
                        .tag(page)
                }
                .navigationSplitViewColumnWidth(min: 160, ideal: 200)
            } detail: {
                switch selectedPage {
                case .dayReview:  DayReviewTabView()
                case .todos:      TodosView()
                case .playground: PromptPlayground()
                case .lessons:    LessonsView()
                }
            }
            .environmentObject(todoStore)
            .environmentObject(dayEntryStore)
        }
        .modelContainer(for: [NightReviewEntry.self, LessonEntry.self])
        .defaultSize(width: 1100, height: 700)
    }
}
