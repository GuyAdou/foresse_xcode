import SwiftUI

// MARK: - Filter

enum TodoFilter: String, CaseIterable { case all = "All", today = "Today" }

// MARK: - Main

struct TodosView: View {
    @EnvironmentObject private var store: TodoStore
    @State private var filter: TodoFilter = .all
    @State private var newTitle = ""
    @State private var expandedSubtask: UUID? = nil
    @FocusState private var newTitleFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $filter) {
                ForEach(TodoFilter.allCases, id: \.self) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal).padding(.vertical, 10)

            Divider()

            List {
                ForEach(store.items.filter {
                    !$0.isCompleted && (filter == .all || ($0.dueDate.map { Calendar.current.isDateInToday($0) } ?? false))
                }) { item in
                    TodoRow(
                        item: item,
                        isExpanded: expandedSubtask == item.id,
                        onToggleExpand: {
                            expandedSubtask = expandedSubtask == item.id ? nil : item.id
                        }
                    )
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                }

                // Add row
                HStack(spacing: 10) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(.blue).font(.system(size: 20))
                    TextField("New reminder…", text: $newTitle)
                        .textFieldStyle(.plain)
                        .focused($newTitleFocused)
                        .onSubmit {
                            let t = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !t.isEmpty { store.add(title: t) }
                            newTitle = ""
                        }
                }
                .padding(.vertical, 10).padding(.horizontal, 12)
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .contentShape(Rectangle())
                .onTapGesture { newTitleFocused = true }
            }
            .listStyle(.plain)
            .animation(.easeOut(duration: 0.2), value: store.items.count)
        }
        .navigationTitle(filter == .today ? "Today" : "All")
    }
}

// MARK: - Todo Row

struct TodoRow: View {
    let item: TodoItem
    let isExpanded: Bool
    let onToggleExpand: () -> Void

    @EnvironmentObject private var store: TodoStore
    @State private var title: String
    @State private var showDatePicker = false
    @State private var newSubtask = ""
    @FocusState private var subtaskFocused: Bool

    init(item: TodoItem, isExpanded: Bool, onToggleExpand: @escaping () -> Void) {
        self.item = item
        self.isExpanded = isExpanded
        self.onToggleExpand = onToggleExpand
        _title = State(initialValue: item.title)
    }

    private var activeSubtasks: [SubTask] { item.subtasks.filter { !$0.isCompleted } }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 10) {

                // Checkbox
                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        store.complete(id: item.id)
                    }
                } label: {
                    Image(systemName: "circle")
                        .font(.system(size: 22)).foregroundStyle(.secondary)
                }
                .buttonStyle(.plain).padding(.top, 2)

                VStack(alignment: .leading, spacing: 5) {
                    // Title — saved on submit and on focus loss via onDisappear
                    TextField("", text: $title)
                        .textFieldStyle(.plain).font(.body)
                        .onSubmit { store.updateTitle(title, id: item.id) }

                    // Chips
                    HStack(spacing: 6) {
                        // Date
                        Button { showDatePicker.toggle() } label: {
                            Label(item.dueDate.map { dateLabel($0) } ?? "Date",
                                  systemImage: "calendar")
                                .font(.caption)
                                .padding(.horizontal, 7).padding(.vertical, 2)
                                .background(chipColor.opacity(0.12))
                                .foregroundStyle(chipColor)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: $showDatePicker, arrowEdge: .bottom) {
                            DatePickerPopover(
                                date: item.dueDate,
                                onSelect: { store.updateDueDate($0, id: item.id) },
                                onClear:  { store.updateDueDate(nil, id: item.id); showDatePicker = false }
                            )
                        }

                        // Category
                        Button {
                            store.updateCategory(
                                item.category == "Task" ? "Project" : "Task",
                                id: item.id
                            )
                        } label: {
                            Label(item.category,
                                  systemImage: item.category == "Project" ? "folder" : "checkmark")
                                .font(.caption)
                                .padding(.horizontal, 7).padding(.vertical, 2)
                                .background(Color.secondary.opacity(0.1))
                                .foregroundStyle(.secondary)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer()

                // Subtask toggle
                Button(action: onToggleExpand) {
                    Image(systemName: isExpanded ? "minus.circle" : "plus.circle")
                        .font(.system(size: 18))
                        .foregroundStyle(isExpanded ? Color.red : Color.blue)
                }
                .buttonStyle(.plain).padding(.top, 4)
            }
            .padding(.horizontal, 12).padding(.vertical, 10)

            // Subtasks section
            if isExpanded || !activeSubtasks.isEmpty {
                VStack(spacing: 0) {
                    ForEach(activeSubtasks) { sub in
                        SubtaskRow(sub: sub, parentId: item.id)
                        Divider().padding(.leading, 50)
                    }

                    if isExpanded {
                        HStack(spacing: 10) {
                            Spacer().frame(width: 26)
                            Image(systemName: "circle")
                                .font(.system(size: 16)).foregroundStyle(.tertiary)
                            TextField("New subtask…", text: $newSubtask)
                                .textFieldStyle(.plain).font(.subheadline)
                                .focused($subtaskFocused)
                                .onSubmit {
                                    let t = newSubtask.trimmingCharacters(in: .whitespacesAndNewlines)
                                    if !t.isEmpty { store.addSubtask(title: t, to: item.id) }
                                    newSubtask = ""
                                    subtaskFocused = true
                                }
                        }
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .onAppear { subtaskFocused = true }
                    }
                }
                .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
            }

            Divider().padding(.leading, 36)
        }
        .onDisappear { store.updateTitle(title, id: item.id) }
        .onChange(of: item.title) { title = item.title }
    }

    private var chipColor: Color {
        guard let d = item.dueDate else { return .blue }
        if Calendar.current.isDateInToday(d) { return .blue }
        if d < Date() { return .red }
        return .secondary
    }

    private func dateLabel(_ d: Date) -> String {
        let c = Calendar.current
        if c.isDateInToday(d)     { return "Today" }
        if c.isDateInTomorrow(d)  { return "Tomorrow" }
        if c.isDateInYesterday(d) { return "Yesterday" }
        return d.formatted(.dateTime.month(.abbreviated).day())
    }
}

// MARK: - Subtask Row

struct SubtaskRow: View {
    let sub: SubTask
    let parentId: UUID
    @EnvironmentObject private var store: TodoStore
    @State private var title: String

    init(sub: SubTask, parentId: UUID) {
        self.sub = sub
        self.parentId = parentId
        _title = State(initialValue: sub.title)
    }

    var body: some View {
        HStack(spacing: 10) {
            Spacer().frame(width: 26)
            Button { store.completeSubtask(subtaskId: sub.id, parentId: parentId) } label: {
                Image(systemName: "circle").font(.system(size: 16)).foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            TextField("", text: $title)
                .textFieldStyle(.plain).font(.subheadline)
                .onSubmit { store.updateSubtaskTitle(title, subtaskId: sub.id, parentId: parentId) }
            Spacer()
        }
        .padding(.horizontal, 12).padding(.vertical, 7)
        .onDisappear { store.updateSubtaskTitle(title, subtaskId: sub.id, parentId: parentId) }
        .onChange(of: sub.title) { title = sub.title }
    }
}

// MARK: - Date Picker Popover

struct DatePickerPopover: View {
    let date: Date?
    let onSelect: (Date) -> Void
    let onClear: () -> Void
    @State private var picked: Date

    init(date: Date?, onSelect: @escaping (Date) -> Void, onClear: @escaping () -> Void) {
        self.date = date
        self.onSelect = onSelect
        self.onClear = onClear
        _picked = State(initialValue: date ?? Date())
    }

    var body: some View {
        VStack(spacing: 8) {
            DatePicker("", selection: $picked, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .onChange(of: picked) { onSelect(picked) }
                .padding()
            if date != nil {
                Button("Remove date", action: onClear)
                    .buttonStyle(.bordered).padding(.bottom, 10)
            }
        }
        .frame(width: 300)
    }
}
