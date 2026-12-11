//
//  pomodoroApp.swift
//  pomodoro
//
//  Created by Erick Dutra on 10/11/26.
//

import SwiftUI
import UserNotifications

private let notificationDelegate = NotificationDelegate()

@main
struct pomodoroApp: App {
    @State private var store = PomodoroStore()

    init() {
        let center = UNUserNotificationCenter.current()
        center.delegate = notificationDelegate
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    var body: some Scene {
        MenuBarExtra {
            ContentView()
                .environment(store)
        } label: {
            Image(systemName: store.isBreak ? "cup.and.saucer.fill" : "timer")
            if store.active != nil {
                Text(store.menuBarTitle).monospacedDigit()
            }
        }
        .menuBarExtraStyle(.window)
    }
}
