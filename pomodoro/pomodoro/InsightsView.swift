//
//  InsightsView.swift
//  pomodoro
//

import SwiftUI

struct InsightsView: View {
    @Environment(PomodoroStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Eyebrow("SEU RITMO")
                Text("Visão geral").font(.system(size: 20, weight: .semibold))
            }
            HStack(spacing: 8) {
                metric("Focos concluídos", "\(store.completedFocus.count)")
                metric("Tempo em foco", String(format: "%.1fh", store.focusHours))
                metric("Interrupções", "\(store.interruptionRate)%")
            }
            Eyebrow("ESTIMADO × REALIZADO")
            ScrollView {
                VStack(spacing: 8) {
                    let tasks = store.tasks.filter { $0.status != .done || store.actualPomodoros(for: $0) > 0 }
                    if tasks.isEmpty {
                        Text("Conclua um foco para ver o progresso aqui.")
                            .font(.system(size: 12)).foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity).padding(.vertical, 20)
                    }
                    ForEach(tasks) { task in
                        let actual = store.actualPomodoros(for: task)
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Circle().fill(Theme.tagColor(task.tag)).frame(width: 7, height: 7)
                                Text(task.title).font(.system(size: 12, weight: .medium)).lineLimit(1)
                                Spacer()
                                Text("\(actual) / \(task.estimatedPomodoros)")
                                    .font(.system(size: 11)).foregroundStyle(Theme.muted)
                            }
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Theme.line)
                                    Capsule().fill(Theme.green)
                                        .frame(width: geo.size.width * min(1, Double(actual) / Double(max(1, task.estimatedPomodoros))))
                                }
                            }
                            .frame(height: 5)
                        }
                    }
                }
            }
        }
        .padding(14)
    }

    private func metric(_ label: String, _ value: String) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.system(size: 10)).foregroundStyle(Theme.muted)
                Text(value).font(.system(size: 22, weight: .semibold))
            }
        }
    }
}
