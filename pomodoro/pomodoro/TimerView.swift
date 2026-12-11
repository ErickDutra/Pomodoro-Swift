//
//  TimerView.swift
//  pomodoro
//

import SwiftUI

struct TimerView: View {
    @Environment(PomodoroStore.self) private var store
    var onDistraction: () -> Void
    var onInterrupt: () -> Void
    @State private var quickTitle = ""

    var body: some View {
        VStack(spacing: 14) {
            cycleDots
            focusCard
            if store.active == nil {
                taskPicker
            } else if !store.isBreak {
                protectNote
            }
            Spacer(minLength: 0)
        }
        .padding(14)
    }

    private var cycleDots: some View {
        HStack(spacing: 6) {
            Text("Ciclo").font(.system(size: 11)).foregroundStyle(Theme.muted)
            ForEach(0..<store.settings.cyclesUntilLongBreak, id: \.self) { i in
                Circle()
                    .fill(i < store.cycle ? Theme.green : Theme.line)
                    .frame(width: 8, height: 8)
            }
            Text("\(store.cycle)/\(store.settings.cyclesUntilLongBreak)")
                .font(.system(size: 11)).foregroundStyle(Theme.muted)
            Spacer()
            if store.cycle > 0 || store.active != nil {
                Button("Encerrar ciclo") { store.endCycle() }
                    .buttonStyle(SoftButtonStyle())
            }
        }
    }

    private var focusCard: some View {
        Card {
            VStack(spacing: 10) {
                if let task = store.selectedTask, store.active != nil, !store.isBreak {
                    HStack(spacing: 8) {
                        Circle().fill(Theme.tagColor(task.tag)).frame(width: 8, height: 8)
                        VStack(alignment: .leading, spacing: 0) {
                            Eyebrow("FOCANDO AGORA")
                            Text(task.title).font(.system(size: 13, weight: .medium)).lineLimit(1)
                        }
                        Spacer()
                    }
                } else if store.isBreak {
                    VStack(spacing: 2) {
                        Label(store.active?.type == .longBreak ? "Pausa longa" : "Pausa curta",
                              systemImage: "sparkles")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.green)
                        Text(breakIdeas[store.cycle % breakIdeas.count])
                            .font(.system(size: 13))
                    }
                } else {
                    Eyebrow("TEMPO DE FOCO")
                }

                VStack(spacing: 0) {
                    if store.isOvertime {
                        Text("OVERTIME").font(.system(size: 10, weight: .bold)).tracking(1.5)
                    }
                    Text(store.menuBarTitle)
                        .font(.system(size: 64, weight: .light, design: .rounded))
                        .monospacedDigit()
                }
                .foregroundStyle(store.isOvertime ? Theme.red : (store.isBreak ? Theme.green : Theme.ink))

                Text(hint)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)

                controls

                if store.active?.type == .focus {
                    Button(action: onDistraction) {
                        Label("Anotar distração", systemImage: "plus")
                    }
                    .buttonStyle(SoftButtonStyle())
                    .keyboardShortcut("d", modifiers: [])
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private var controls: some View {
        if let active = store.active {
            HStack(spacing: 10) {
                Button { store.togglePause() } label: {
                    Image(systemName: active.pausedAt == nil ? "pause.fill" : "play.fill")
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(SoftButtonStyle())
                Button {
                    store.complete(store.isOvertime ? .extended : .completed, notify: false)
                } label: {
                    Label(store.isBreak ? "Encerrar pausa" : (store.isOvertime ? "Terminar agora" : "Concluir foco"),
                          systemImage: "checkmark")
                }
                .buttonStyle(PrimaryButtonStyle())
                if !store.isBreak {
                    Button("Interromper", action: onInterrupt)
                        .buttonStyle(.plain)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.red)
                }
            }
        } else {
            Button { store.startFocus() } label: {
                Label("Iniciar foco", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(store.selectedTaskId == nil)
        }
    }

    private var hint: String {
        if store.isPaused { return "Timer pausado" }
        if store.isOvertime { return "Termine com calma — há uma tolerância de tempo extra" }
        if store.isBreak { return "O próximo foco começa quando você estiver pronto" }
        if store.active != nil { return "O timer continua mesmo com o menu fechado" }
        return "Escolha uma tarefa abaixo para começar"
    }

    private var taskPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Eyebrow("MINHAS TAREFAS")
            ScrollView {
                VStack(spacing: 6) {
                    let open = store.tasks.filter { $0.status != .done }
                    if open.isEmpty {
                        Text("Nenhuma tarefa ainda. Crie uma abaixo.")
                            .font(.system(size: 12)).foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                    ForEach(open) { task in
                        TaskPickRow(task: task, selected: store.selectedTaskId == task.id)
                            .onTapGesture { store.selectedTaskId = task.id }
                    }
                }
            }
            HStack(spacing: 8) {
                Image(systemName: "plus").foregroundStyle(Theme.muted)
                TextField("Criar tarefa rápida e selecionar…", text: $quickTitle)
                    .textFieldStyle(.plain)
                    .onSubmit {
                        store.addTask(title: quickTitle, select: true)
                        quickTitle = ""
                    }
                Text("ENTER").font(.system(size: 9, weight: .semibold)).foregroundStyle(Theme.muted)
            }
            .padding(10)
            .background(Theme.paper, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
        }
    }

    private var protectNote: some View {
        Card {
            HStack(spacing: 10) {
                Image(systemName: "sparkles").foregroundStyle(Theme.green)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Proteja este tempo").font(.system(size: 13, weight: .semibold))
                    Text("Se algo surgir, anote como distração e decida depois.")
                        .font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
                Spacer()
                let count = store.distractions.filter { $0.sessionId == store.active?.id }.count
                Text("\(count)").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.green)
            }
        }
    }
}

private struct TaskPickRow: View {
    let task: TaskItem
    let selected: Bool
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                .foregroundStyle(selected ? Theme.green : Theme.muted)
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title).font(.system(size: 13, weight: .medium)).lineLimit(1)
                HStack(spacing: 4) {
                    Circle().fill(Theme.tagColor(task.tag)).frame(width: 6, height: 6)
                    Text("\(task.tag) · \(task.estimatedPomodoros) pomodoros")
                        .font(.system(size: 11)).foregroundStyle(Theme.muted)
                }
            }
            Spacer()
            if task.status == .doing {
                Text("EM ANDAMENTO").font(.system(size: 9, weight: .bold)).foregroundStyle(Theme.green)
            }
        }
        .padding(10)
        .background(selected ? Theme.green.opacity(0.08) : Theme.paper, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(selected ? Theme.green : Theme.line))
        .contentShape(Rectangle())
    }
}
