import SwiftUI
import UIKit

@MainActor
struct PhoneIconSettings: View {
    let language: CalendarLanguage
    // nil is the fresh primary icon; recognize the previous light alternate too.
    private static var selectedIcon: String? {
        let name = UIApplication.shared.alternateIconName
        return name == "AppIconLight" ? nil : name
    }
    @State private var current = Self.selectedIcon
    @State private var changing = false
    @State private var failure: String?
    @Environment(\.scenePhase) private var scenePhase
    private func text(_ zh: String, _ en: String) -> String { language.text(zh, en) }
    var body: some View {
        Section(text("App图标", "App icon")) {
            HStack(spacing: 16) {
                choice(name: nil, image: "IconPreviewLight", label: text("清新亮色（默认）", "Fresh light (default)"), id: "icon-light")
                choice(name: "AppIconDark", image: "IconPreviewDark", label: text("经典深色", "Classic dark"), id: "icon-dark")
            }.padding(.vertical, 8)
            Text(text("更换桌面图标，界面外观仍由上方设置控制。", "Changes the Home Screen icon. Interface appearance uses the setting above."))
                .font(.footnote).foregroundStyle(.secondary)
            if !UIApplication.shared.supportsAlternateIcons {
                Text(text("当前设备不支持更换App图标。", "This device does not support alternate icons."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if let failure { Text(failure).font(.footnote).foregroundStyle(.red).accessibilityIdentifier("icon-change-error") }
        }
        .onAppear { current = Self.selectedIcon }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { current = Self.selectedIcon }
        }
    }
    private func choice(name: String?, image: String, label: String, id: String) -> some View {
        Button {
            guard current != name, !changing else { return }
            changing = true; failure = nil
            UIApplication.shared.setAlternateIconName(name) { error in
                Task { @MainActor in
                    current = Self.selectedIcon
                    changing = false
                    if let error { failure = text("图标更换失败：", "Unable to change icon: ") + error.localizedDescription }
                }
            }
        } label: {
            VStack(spacing: 8) {
                Image(image).resizable().frame(width: 54, height: 54)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.primary.opacity(0.06)))
                Text(label).font(.caption)
                Image(systemName: current == name ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(current == name ? Color.accentColor : Color.secondary.opacity(0.4))
            }.frame(maxWidth: .infinity).padding(.vertical, 4).contentShape(Rectangle())
        }
        .buttonStyle(.plain).foregroundStyle(.primary)
        .disabled(changing || !UIApplication.shared.supportsAlternateIcons)
        .accessibilityIdentifier(id)
        .accessibilityLabel(label)
        .accessibilityValue(current == name ? text("已选择", "Selected") : text("未选择", "Not selected"))
    }
}
