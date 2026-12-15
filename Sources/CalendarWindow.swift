import AppKit

/// A native, arrowless status-bar panel with explicit screen-bound placement.
@MainActor
final class CalendarWindow: NSPanel {
    var behavior: NSPopover.Behavior = .transient
    private weak var anchor: NSView?
    private var anchorRect = NSRect.zero
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var theme = CalendarTheme.mint

    func apply(theme: CalendarTheme) {
        self.theme = theme
        appearance = theme.appearance
        contentView?.layer?.borderColor = (theme.isDark ? NSColor.white.withAlphaComponent(0.12) : NSColor.black.withAlphaComponent(0.12)).cgColor
    }

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        isFloatingPanel = true
        level = .popUpMenu
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        animationBehavior = .utilityWindow
        NotificationCenter.default.addObserver(self, selector: #selector(deactivated), name: NSApplication.didResignActiveNotification, object: NSApp)
    }
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    var isShown: Bool { isVisible }
    var contentSize: NSSize {
        get { contentRect(forFrameRect: frame).size }
        set {
            setContentSize(newValue)
            if anchor != nil { position() }
        }
    }
    func show(relativeTo rect: NSRect, of view: NSView, preferredEdge: NSRectEdge) {
        anchor = view
        anchorRect = rect
        contentView?.wantsLayer = true
        contentView?.layer?.cornerRadius = 14
        contentView?.layer?.masksToBounds = true
        contentView?.layer?.borderWidth = 1
        apply(theme: theme)
        position()
        (view as? NSButton)?.highlight(true)
        makeKeyAndOrderFront(nil)
        installMonitors()
    }
    private func position() {
        guard let anchor, let window = anchor.window, let screen = window.screen else { return }
        let target = window.convertToScreen(anchor.convert(anchorRect, to: nil))
        let bounds = screen.visibleFrame.insetBy(dx: 8, dy: 6)
        let x = min(max(target.midX - frame.width / 2, bounds.minX), bounds.maxX - frame.width)
        let top = min(target.minY - 6, bounds.maxY)
        let y = max(bounds.minY, top - frame.height)
        setFrameOrigin(NSPoint(x: x, y: y))
    }
    override func performClose(_ sender: Any?) { orderOut(sender) }
    override func cancelOperation(_ sender: Any?) { orderOut(sender) }
    override func orderOut(_ sender: Any?) {
        super.orderOut(sender)
        (anchor as? NSButton)?.highlight(false)
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        localMonitor = nil
        globalMonitor = nil
    }
    @objc private func deactivated() {
        if behavior == .transient { orderOut(nil) }
    }
    private func installMonitors() {
        guard localMonitor == nil else { return }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown]) { [weak self] event in
            guard let self else { return event }
            if event.type == .keyDown {
                if event.keyCode == 53 { self.orderOut(nil); return nil }
                return event
            }
            guard self.behavior == .transient, event.window !== self else { return event }
            // Leave status-button toggling and native menu tracking to their owners.
            if event.window === self.anchor?.window { return event }
            if let window = event.window, window.level.rawValue >= NSWindow.Level.popUpMenu.rawValue { return event }
            self.orderOut(nil)
            return event
        }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.behavior == .transient else { return }
                self.orderOut(nil)
            }
        }
    }
}
