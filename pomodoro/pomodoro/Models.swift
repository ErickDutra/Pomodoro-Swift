//
//  Models.swift
//  pomodoro
//

import Foundation

enum TaskStatus: String, Codable { case todo, doing, done }
enum SessionType: String, Codable { case focus, shortBreak, longBreak }
enum Outcome: String, Codable { case completed, interrupted, extended }

struct TaskItem: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var estimatedPomodoros = 1
    var tag = "Pessoal"
    var status: TaskStatus = .todo
}

struct Session: Codable, Identifiable {
    var id: UUID
    var type: SessionType
    var taskId: UUID?
    var plannedDuration: TimeInterval
    var startedAt: Date
    var endedAt: Date
    var outcome: Outcome
}

struct ActiveSession: Codable {
    var id = UUID()
    var type: SessionType
    var taskId: UUID?
    var plannedDuration: TimeInterval
    var startedAt = Date()
    var pausedMs: TimeInterval = 0
    var pausedAt: Date?
}

struct Distraction: Codable, Identifiable {
    var id = UUID()
    var sessionId: UUID
    var note: String
    var createdAt = Date()
    var resolved = false
}

struct Settings: Codable, Equatable {
    var focusMinutes = 25
    var shortBreakMinutes = 5
    var longBreakMinutes = 15
    var cyclesUntilLongBreak = 4
    var overtimeGraceSeconds = 120
}

let availableTags = ["Trabalho", "Estudo", "Pessoal", "Saúde"]
let breakIdeas = [
    "Levante e alongue os ombros",
    "Beba um copo d’água",
    "Olhe pela janela por um minuto",
    "Respire fundo e descanse os olhos",
]

func formatTime(_ seconds: TimeInterval) -> String {
    let total = Int(abs(seconds).rounded(.down))
    return String(format: "%02d:%02d", total / 60, total % 60)
}
