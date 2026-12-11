//
//  Theme.swift
//  pomodoro
//

import SwiftUI

enum Theme {
    static let ink = Color(red: 0.118, green: 0.161, blue: 0.141)
    static let muted = Color(red: 0.463, green: 0.502, blue: 0.471)
    static let green = Color(red: 0.157, green: 0.357, blue: 0.282)
    static let greenDark = Color(red: 0.114, green: 0.286, blue: 0.224)
    static let cream = Color(red: 0.965, green: 0.957, blue: 0.933)
    static let paper = Color(red: 1.0, green: 0.996, blue: 0.980)
    static let line = Color(red: 0.906, green: 0.898, blue: 0.867)
    static let red = Color(red: 0.894, green: 0.400, blue: 0.318)

    static func tagColor(_ tag: String) -> Color {
        switch tag {
        case "Trabalho": return green
        case "Estudo": return Color(red: 0.36, green: 0.45, blue: 0.80)
        case "Saúde": return Color(red: 0.85, green: 0.55, blue: 0.20)
        default: return Color(red: 0.62, green: 0.40, blue: 0.70)
        }
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(
                (configuration.isPressed ? Theme.greenDark : Theme.green)
                    .opacity(isEnabled ? 1 : 0.4),
                in: Capsule())
    }
}

struct SoftButtonStyle: ButtonStyle {
    var tint: Color = Theme.ink
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Theme.paper, in: Capsule())
            .overlay(Capsule().stroke(Theme.line))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.paper, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
    }
}

struct Eyebrow: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .tracking(1)
            .foregroundStyle(Theme.muted)
    }
}
