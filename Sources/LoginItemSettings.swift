import Combine
import Foundation
import ServiceManagement

@MainActor
protocol LoginItemService {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() throws
}

private struct SystemLoginItemService: LoginItemService {
    var status: SMAppService.Status { SMAppService.mainApp.status }
    func register() throws { try SMAppService.mainApp.register() }
    func unregister() throws { try SMAppService.mainApp.unregister() }
}

/// The system registration is the source of truth, rather than a saved UI boolean.
@MainActor
final class LoginItemSettings: ObservableObject {
    @Published private(set) var status: SMAppService.Status = .notRegistered
    @Published var errorMessage: String?
    private let service: LoginItemService

    init(service: LoginItemService? = nil) {
        self.service = service ?? SystemLoginItemService()
        refresh()
    }
    var isRequested: Bool { status == .enabled || status == .requiresApproval }
    var needsApproval: Bool { status == .requiresApproval }
    var title: String { needsApproval ? "登录时启动（待系统允许）" : "登录时启动" }

    func localizedTitle(_ language: CalendarLanguage) -> String {
        language.text(title, needsApproval ? "Launch at login (approval needed)" : "Launch at login")
    }
    func refresh() { status = service.status }
    func setEnabled(_ enabled: Bool) {
        errorMessage = nil
        refresh()
        do {
            if enabled && !isRequested { try service.register() }
            if !enabled && isRequested { try service.unregister() }
        } catch {
            errorMessage = error.localizedDescription
        }
        refresh()
    }
    func openSystemSettings() { SMAppService.openSystemSettingsLoginItems() }
}
