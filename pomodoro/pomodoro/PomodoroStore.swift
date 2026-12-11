//
//  PomodoroStore.swift
//  pomodoro
//

import AppKit
import Foundation
import Observation
import UserNotifications

@Observable
final class PomodoroStore {
    var tasks: [TaskItem] = []
    var sessions: [Session] = []
    var distractions: [Distraction] = []
    var settings = Settings()
    var active: ActiveSession?
    var cycle = 0
    var selectedTaskId: UUID?
    var now = Date()

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var overtimeNotifiedFor: UUID?
    @ObservationIgnored private let defaultsKey = "tempo.state.v1"

    private struct Snapshot: Codable {
        var tasks: [TaskItem]
        var sessions: [Session]
        var distractions: [Distraction]
        var settings: Settings
        var active: ActiveSession?
        var cycle: Int
        var selectedTaskId: UUID?
    }

    init() {
        load()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    // MARK: - Derived state

    var selectedTask: TaskItem? {
        tasks.first { $0.id == (active?.taskId ?? selectedTaskId) }
    }

    var elapsed: TimeInterval {
        guard let active else { return 0 }
        return (active.pausedAt ?? now).timeIntervalSince(active.startedAt) - active.pausedMs
    }

    var remaining: TimeInterval {
        guard let active else { return TimeInterval(settings.focusMinutes * 60) }
        return active.plannedDuration - elapsed
    }

    var isBreak: Bool { active.map { $0.type != .focus } ?? false }
    var isPaused: Bool { active?.pausedAt != nil }
    var isOvertime: Bool { active?.type == .focus && remaining <= 0 }

    var menuBarTitle: String {
        (isOvertime ? "+" : "") + formatTime(remaining)
    }

    var focusSessions: [Session] { sessions.filter { $0.type == .focus } }
    var completedFocus: [Session] { focusSessions.filter { $0.outcome != .interrupted } }

    var interruptionRate: Int {
        guard !focusSessions.isEmpty else { return 0 }
        let interrupted = focusSessions.filter { $0.outcome == .interrupted }.count
        return Int((Double(interrupted) / Double(focusSessions.count) * 100).rounded())
    }

    var focusHours: Double {
        completedFocus.reduce(0) { $0 + $1.plannedDuration } / 3600
    }

    func actualPomodoros(for task: TaskItem) -> Int {
        completedFocus.filter { $0.taskId == task.id }.count
    }

    // MARK: - Timer control

    private func tick() {
        now = Date()
        guard let active, active.pausedAt == nil, remaining <= 0 else { return }
        if active.type != .focus {
            complete(.completed)
        } else if remaining <= -TimeInterval(settings.overtimeGraceSeconds) {
            complete(.extended)
        } else if overtimeNotifiedFor != active.id {
            overtimeNotifiedFor = active.id
            notify("Tempo de foco acabou", "Termine com calma — há uma tolerância de alguns minutos.")
        }
    }

    func startFocus() {
        guard let id = selectedTaskId, let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[index].status = .doing
        active = ActiveSession(
            type: .focus, taskId: id,
            plannedDuration: TimeInterval(settings.focusMinutes * 60))
        persist()
    }

    func togglePause() {
        guard var session = active else { return }
        if let pausedAt = session.pausedAt {
            session.pausedMs += Date().timeIntervalSince(pausedAt)
            session.pausedAt = nil
        } else {
            session.pausedAt = Date()
        }
        active = session
        persist()
    }

    /// `notify` is false when the user ends the block by hand, so they aren't alerted about their own click.
    func complete(_ outcome: Outcome, notify shouldNotify: Bool = true) {
        guard let session = active else { return }
        sessions.append(Session(
            id: session.id, type: session.type, taskId: session.taskId,
            plannedDuration: session.plannedDuration, startedAt: session.startedAt,
            endedAt: Date(), outcome: outcome))

        if session.type == .focus && outcome != .interrupted {
            let next = cycle + 1
            let long = next >= settings.cyclesUntilLongBreak
            cycle = long ? 0 : next
            let minutes = long ? settings.longBreakMinutes : settings.shortBreakMinutes
            active = ActiveSession(
                type: long ? .longBreak : .shortBreak,
                plannedDuration: TimeInterval(minutes * 60))
            if shouldNotify { notify("Foco concluído", long ? "Hora de uma pausa longa." : "Respire. Sua pausa começou.") }
        } else {
            active = nil
            if session.type != .focus && shouldNotify { notify("Pausa concluída", "Pronto para o próximo foco?") }
        }
        persist()
    }

    /// Closes the current cycle early, keeping the focus blocks already completed.
    /// A focus block still running is recorded as interrupted; a break is just dropped.
    func endCycle() {
        if active?.type == .focus {
            complete(.interrupted)
        } else {
            active = nil
        }
        cycle = 0
        persist()
    }

    // MARK: - Tasks & distractions

    func addTask(title: String, tag: String = "Pessoal", select: Bool = false) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let task = TaskItem(title: trimmed, tag: tag)
        tasks.append(task)
        if select { selectedTaskId = task.id }
        persist()
    }

    func updateTask(_ id: UUID, _ change: (inout TaskItem) -> Void) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        change(&tasks[index])
        persist()
    }

    func deleteTask(_ id: UUID) {
        tasks.removeAll { $0.id == id }
        if selectedTaskId == id { selectedTaskId = nil }
        persist()
    }

    func addDistraction(_ note: String) {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let active, !trimmed.isEmpty else { return }
        distractions.append(Distraction(sessionId: active.id, note: trimmed))
        persist()
    }

    func resolveDistraction(_ id: UUID, asTask: Bool) {
        guard let index = distractions.firstIndex(where: { $0.id == id }) else { return }
        if asTask { addTask(title: distractions[index].note) }
        distractions[index].resolved = true
        persist()
    }

    // MARK: - Persistence

    func persist() {
        let snapshot = Snapshot(
            tasks: tasks, sessions: sessions, distractions: distractions, settings: settings,
            active: active, cycle: cycle, selectedTaskId: selectedTaskId)
        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: defaultsKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        tasks = snapshot.tasks
        sessions = snapshot.sessions
        distractions = snapshot.distractions
        settings = snapshot.settings
        active = snapshot.active
        cycle = snapshot.cycle
        selectedTaskId = snapshot.selectedTaskId
    }

    // MARK: - Export

    func export(csv: Bool) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = csv ? "tempo-dados.csv" : "tempo-dados.json"
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }

        let content: String
        if csv {
            let iso = ISO8601DateFormatter()
            let rows = sessions.map { s -> String in
                let title = tasks.first { $0.id == s.taskId }?.title ?? ""
                return [s.id.uuidString, s.type.rawValue, title, "\(Int(s.plannedDuration / 60))",
                        s.outcome.rawValue, iso.string(from: s.startedAt), iso.string(from: s.endedAt)]
                    .map { "\"" + $0.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
                    .joined(separator: ",")
            }
            content = (["id,type,task,planned_minutes,outcome,started_at,ended_at"] + rows)
                .joined(separator: "\n")
        } else {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let snapshot = Snapshot(
                tasks: tasks, sessions: sessions, distractions: distractions, settings: settings,
                active: nil, cycle: cycle, selectedTaskId: nil)
            content = (try? encoder.encode(snapshot)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        }
        try? content.write(to: url, atomically: true, encoding: .utf8)
    }

    // MARK: - Notifications

    func notify(_ title: String, _ body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }
}

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
