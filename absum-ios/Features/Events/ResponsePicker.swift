//
//  ResponsePicker.swift
//  absum-ios
//
//  Created by cediackermann on 23.11.2026.
//

import SwiftUI

struct ResponsePicker: View {
    typealias Style = ResponseButton.Style

    let selection: ResponseStatus?
    var style: Style = .regular
    let onSelect: (ResponseStatus) -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: style == .regular ? 8 : 4) {
            ForEach(ResponseStatus.allCases) { status in
                let isSelected = status == selection
                ResponseButton(
                    status: status,
                    isSelected: isSelected,
                    isDimmed: selection != nil && !isSelected,
                    style: style
                ) {
                    onSelect(status)
                }
            }
        }
        .animation(.snappy, value: selection)
        .animation(.snappy, value: isEnabled)
    }
}

struct ResponseButton: View {
    enum Style {
        case regular
        case compact
    }
    let status: ResponseStatus
    var isSelected: Bool = false
    var isDimmed: Bool = false
    var style: Style = .regular
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled
    var body: some View {
        let baseButton = Button(action: action) {
            Image(systemName: status.systemImage)
                .resizable()
                .scaledToFit()
                .frame(height: style == .regular ? 28 : 18)
                .frame(
                    minWidth: style == .regular ? nil : 32,
                    maxWidth: style == .regular ? .infinity : nil,
                    minHeight: style == .regular ? 44 : 32
                )
                .contentShape(.rect)
                .foregroundStyle(foreground)
        }
        .accessibilityLabel(Text(status.title))
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        switch style {
        case .regular:
            baseButton
                .buttonStyle(.glass(.regular.tint(tint)))
        case .compact:
            baseButton
                .buttonStyle(.plain)
        }
    }
    
    // MARK: - Colours
    
    private var tint: Color? {
        guard isSelected else { return nil }
        return isEnabled ? status.color : Color(.systemGray3)
    }
    private var foreground: Color {
        switch style {
        case .regular:
            if isSelected { return .white }
            return isEnabled ? status.color : Color(.tertiaryLabel)
        case .compact:
            if !isEnabled {
                return isSelected ? Color(.systemGray) : Color(.tertiaryLabel)
            }
            if isSelected || !isDimmed {
                return status.color
            }
            return status.color.opacity(0.3)
        }
    }
}
