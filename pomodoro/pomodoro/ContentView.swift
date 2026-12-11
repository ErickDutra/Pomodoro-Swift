//
//  ContentView.swift
//  pomodoro
//
//  Created by Erick Dutra on 10/11/26.
//

import SwiftUI

enum Tab { case timer, tasks, insights }

private enum Sheet: Identifiable {
    case settings, review, distraction, interrupt
    var id: Self { self }
}

struct CloseSheetAction {
    var action: () -> Void = {}
    init(_ action: @escaping () -> Void = {}) { self.action = action }
    func callAsFunction() { action() }
}

private struct CloseSheetKey: EnvironmentKey {
    static let defaultValue = CloseSheetAction()
}

extension EnvironmentValues {
    var closeSheet: CloseSheetAction {
        get { self[CloseSheetKey.self] }
        set { self[CloseSheetKey.self] = newValue }
    }
}

struct ContentView: View {
    @Environment(PomodoroStore.self) private var store
    @State private var tab: Tab = .timer
    @State private var sheet: Sheet?

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().overlay(Theme.line)
            Group {
                switch tab {
                case .timer:
                    TimerView(onDistraction: { sheet = .distraction },
                              onInterrupt: { sheet = .interrupt })
                case .tasks:
                    TasksView(onFocus: { id in
                        store.selectedTaskId = id
                        tab = .timer
                    })
                case .insights:
                    InsightsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 400, height: 580)
        .background(Theme.cream)
        .overlay {
            if let current = sheet {
                ZStack {
                    Color.black.opacity(0.25)
                        .onTapGesture { sheet = nil }
                    Group {
                        switch current {
                        case .settings: SettingsSheet()
                        case .review: ReviewSheet()
                        case .distraction: DistractionSheet()
                        case .interrupt: InterruptSheet()
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(radius: 12)
                }
                .environment(\.closeSheet, CloseSheetAction { sheet = nil })
            }
        }
        .foregroundStyle(Theme.ink)
        .preferredColorScheme(.light)
        .environment(\.colorScheme, .light)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: store.isBreak ? "cup.and.saucer.fill" : "timer")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Theme.green, in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 0) {
                Text("Tempo").font(.system(size: 14, weight: .semibold))
                Text(subtitle).font(.system(size: 11)).foregroundStyle(Theme.muted)
            }
            Spacer()
            tabButton(.timer, "timer")
            tabButton(.tasks, "checklist")
            tabButton(.insights, "chart.bar")
            Menu {
                Button("Fechar o dia") { sheet = .review }
                Button("Preferências…") { sheet = .settings }
                Divider()
                Button("Exportar CSV…") { store.export(csv: true) }
                Button("Exportar JSON…") { store.export(csv: false) }
                Divider()
                Button("Sair do Tempo") { NSApplication.shared.terminate(nil) }
                    .keyboardShortcut("q")
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundStyle(Theme.ink)
                    .frame(width: 28, height: 28)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var subtitle: String {
        guard store.active != nil else { return "Pronto para começar" }
        return store.isBreak ? "Pausa em andamento" : "Foco em andamento"
    }

    private func tabButton(_ value: Tab, _ symbol: String) -> some View {
        Button { tab = value } label: {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(tab == value ? Color.white : Theme.muted)
                .frame(width: 30, height: 28)
                .background(tab == value ? Theme.green : .clear, in: RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ContentView().environment(PomodoroStore())
}
