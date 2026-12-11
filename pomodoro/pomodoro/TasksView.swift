//
//  TasksView.swift
//  pomodoro
//

import SwiftUI

struct TasksView: View {
    @Environment(PomodoroStore.self) private var store
    var onFocus: (UUID) -> Void
    @State private var title = ""
    @State private var tag = "Pessoal"

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Eyebrow("PLANEJAMENTO")
                Text("Suas tarefas").font(.system(size: 20, weight: .semibold))
            }
            HStack(spacing: 8) {
                TextField("Nova tarefa…", text: $title)
                    .textFieldStyle(.plain)
                    .onSubmit(add)
                Picker("", selection: $tag) {
                    ForEach(availableTags, id: \.self) { Text($0) }
                }
                .labelsHidden()
                .fixedSize()
                Button("Adicionar", action: add)
                    .buttonStyle(SoftButtonStyle(tint: Theme.green))
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(10)
            .background(Theme.paper, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    section("Em andamento", .doing)
                    section("A fazer", .todo)
                    section("Concluídas", .done)
                }
            }
        }
        .padding(14)
    }

    private func add() {
        store.addTask(title: title, tag: tag)
        title = ""
    }

    @ViewBuilder
    private func section(_ name: String, _ status: TaskStatus) -> some View {
        let items = store.tasks.filter { $0.status == status }
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Eyebrow("\(name.uppercased()) · \(items.count)")
                ForEach(items) { task in row(task) }
            }
        }
    }

    private func row(_ task: TaskItem) -> some View {
        HStack(spacing: 10) {
            Circle().fill(Theme.tagColor(task.tag)).frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(size: 13, weight: .medium))
                    .strikethrough(task.status == .done)
                    .lineLimit(2)
                Text("\(task.tag) · \(task.estimatedPomodoros) blocos estimados")
                    .font(.system(size: 11)).foregroundStyle(Theme.muted)
            }
            Spacer()
            if task.status != .done {
                Button("Focar") { onFocus(task.id) }
                    .buttonStyle(SoftButtonStyle(tint: Theme.green))
                    .disabled(store.active != nil)
            }
            Menu {
                if task.status == .done {
                    Button("Reabrir") { store.updateTask(task.id) { $0.status = .todo } }
                } else {
                    Button("Concluir") { store.updateTask(task.id) { $0.status = .done } }
                }
                Button("Mais um bloco") { store.updateTask(task.id) { $0.estimatedPomodoros += 1 } }
                Button("Menos um bloco") {
                    store.updateTask(task.id) { $0.estimatedPomodoros = max(1, $0.estimatedPomodoros - 1) }
                }
                Divider()
                Button("Excluir", role: .destructive) { store.deleteTask(task.id) }
            } label: {
                Image(systemName: "ellipsis").frame(width: 22, height: 22)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
        .padding(10)
        .background(Theme.paper, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
    }
}
