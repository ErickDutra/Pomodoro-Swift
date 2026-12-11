//
//  Sheets.swift
//  pomodoro
//

import ServiceManagement
import SwiftUI

struct DistractionSheet: View {
    @Environment(PomodoroStore.self) private var store
    @Environment(\.closeSheet) private var dismiss
    @State private var note = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Tire isso da cabeça").font(.system(size: 17, weight: .semibold))
            Text("Anote em uma linha e volte ao foco. O timer continua rodando.")
                .font(.system(size: 12)).foregroundStyle(Theme.muted)
            TextField("Ex: responder e-mail da Ana…", text: $note)
                .textFieldStyle(.roundedBorder)
                .focused($focused)
                .onSubmit(save)
            HStack {
                Button("Cancelar") { dismiss() }
                    .buttonStyle(SoftButtonStyle())
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Guardar distração", action: save)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(note.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(18)
        .frame(width: 340)
        .background(Theme.cream)
        .onAppear { focused = true }
    }

    private func save() {
        store.addDistraction(note)
        dismiss()
    }
}

struct InterruptSheet: View {
    @Environment(PomodoroStore.self) private var store
    @Environment(\.closeSheet) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Interromper este foco?").font(.system(size: 17, weight: .semibold))
            Text("Este bloco não contará nas estatísticas nem no ciclo atual.")
                .font(.system(size: 12)).foregroundStyle(Theme.muted)
            HStack {
                Button("Continuar focando") { dismiss() }
                    .buttonStyle(PrimaryButtonStyle())
                    .keyboardShortcut(.defaultAction)
                Spacer()
                Button("Interromper") {
                    store.complete(.interrupted)
                    dismiss()
                }
                .buttonStyle(SoftButtonStyle(tint: Theme.red))
            }
        }
        .padding(18)
        .frame(width: 340)
        .background(Theme.cream)
    }
}

struct SettingsSheet: View {
    @Environment(PomodoroStore.self) private var store
    @Environment(\.closeSheet) private var dismiss
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        @Bindable var store = store
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("PREFERÊNCIAS")
            Text("Personalize seu ritmo").font(.system(size: 17, weight: .semibold))
            Text("As alterações valem a partir do próximo bloco.")
                .font(.system(size: 12)).foregroundStyle(Theme.muted)
            field("Tempo de foco", "min", $store.settings.focusMinutes)
            field("Pausa curta", "min", $store.settings.shortBreakMinutes)
            field("Pausa longa", "min", $store.settings.longBreakMinutes)
            field("Ciclos até pausa longa", "ciclos", $store.settings.cyclesUntilLongBreak)
            field("Tolerância de overtime", "seg", $store.settings.overtimeGraceSeconds)
            Toggle("Abrir ao iniciar o Mac", isOn: $launchAtLogin)
                .font(.system(size: 13))
                .onChange(of: launchAtLogin) { _, enabled in
                    do {
                        if enabled { try SMAppService.mainApp.register() }
                        else { try SMAppService.mainApp.unregister() }
                    } catch {
                        launchAtLogin = SMAppService.mainApp.status == .enabled
                    }
                }
            HStack {
                Spacer()
                Button("Salvar") {
                    store.persist()
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(18)
        .frame(width: 340)
        .background(Theme.cream)
        .onChange(of: store.settings) { store.persist() }
    }

    private func field(_ label: String, _ unit: String, _ value: Binding<Int>) -> some View {
        HStack {
            Text(label).font(.system(size: 13))
            Spacer()
            TextField("", value: value, format: .number)
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.trailing)
                .frame(width: 60)
            Text(unit).font(.system(size: 11)).foregroundStyle(Theme.muted).frame(width: 36, alignment: .leading)
        }
    }
}

struct ReviewSheet: View {
    @Environment(PomodoroStore.self) private var store
    @Environment(\.closeSheet) private var dismiss

    var body: some View {
        let pending = store.distractions.filter { !$0.resolved }
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow("FECHAR O DIA")
            Text("Bom trabalho hoje.").font(.system(size: 17, weight: .semibold))
            Text("Você concluiu \(store.completedFocus.count) blocos de foco. Cuide do que ficou solto antes de ir.")
                .font(.system(size: 12)).foregroundStyle(Theme.muted)
            Eyebrow("DISTRAÇÕES PARA REVISAR · \(pending.count)")
            ScrollView {
                VStack(spacing: 6) {
                    if pending.isEmpty {
                        Label("Tudo resolvido por aqui.", systemImage: "checkmark")
                            .font(.system(size: 12)).foregroundStyle(Theme.green)
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                    }
                    ForEach(pending) { d in
                        HStack {
                            Text(d.note).font(.system(size: 12)).lineLimit(2)
                            Spacer()
                            Button("Virar tarefa") { store.resolveDistraction(d.id, asTask: true) }
                                .buttonStyle(SoftButtonStyle(tint: Theme.green))
                            Button("Descartar") { store.resolveDistraction(d.id, asTask: false) }
                                .buttonStyle(SoftButtonStyle())
                        }
                        .padding(8)
                        .background(Theme.paper, in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
            .frame(maxHeight: 220)
            HStack {
                Spacer()
                Button("Encerrar meu dia") { dismiss() }
                    .buttonStyle(PrimaryButtonStyle())
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(18)
        .frame(width: 360)
        .background(Theme.cream)
    }
}
