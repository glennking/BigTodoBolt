import SwiftUI
import SwiftData

struct TasksView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\TodoItem.createdAt, order: .reverse)]) private var todos: [TodoItem]
    @State private var showingAddTodo = false
    @State private var filterCompleted = false
    @State private var selectedPriority: TodoPriority? = nil

    private var filteredTodos: [TodoItem] {
        todos.filter { todo in
            let completionMatch = filterCompleted ? true : !todo.isCompleted
            let priorityMatch = selectedPriority == nil ? true : todo.priority == selectedPriority
            return completionMatch && priorityMatch
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                filterBar
                if filteredTodos.isEmpty {
                    emptyState
                } else {
                    todoList
                }
            }
            .navigationTitle("Tasks")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddTodo = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.blue)
                    }
                }
            }
            .sheet(isPresented: $showingAddTodo) {
                AddTodoView()
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(title: "Active", isSelected: !filterCompleted) {
                    filterCompleted = false
                }
                FilterChip(title: "All", isSelected: filterCompleted) {
                    filterCompleted = true
                }
                Divider().frame(height: 20)
                ForEach(TodoPriority.allCases, id: \.self) { priority in
                    FilterChip(
                        title: priority.displayName,
                        isSelected: selectedPriority == priority,
                        color: priorityColor(priority)
                    ) {
                        selectedPriority = selectedPriority == priority ? nil : priority
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(Color(.systemGroupedBackground))
    }

    private var todoList: some View {
        List {
            ForEach(filteredTodos) { todo in
                TodoRowView(todo: todo)
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    .listRowBackground(Color(.systemBackground))
            }
            .onDelete(perform: deleteTodos)
        }
        .listStyle(.plain)
        .background(Color(.systemGroupedBackground))
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(.blue.opacity(0.3))
            Text("No tasks yet")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            Text("Tasks captured from your audio will appear here automatically.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }

    private func deleteTodos(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(filteredTodos[index])
        }
        try? modelContext.save()
    }

    private func priorityColor(_ priority: TodoPriority) -> Color {
        switch priority {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }
}
