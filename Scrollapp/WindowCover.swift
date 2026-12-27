import AppKit

/// A clear window directly above the one being scrolled.
/// It keeps that app from noticing the pointer. Otherwise the app sets its own cursor on every move,
/// and the scroll cursor flickers. Clicks land here too, so they stop auto-scroll without pressing anything.
@MainActor
final class WindowCover {
    private var panel: NSPanel?

    var windowNumber: Int? { panel?.windowNumber }

    func show(above windowID: CGWindowID) {
        hide()
        guard let window = ScrollTarget.window(windowID) else { return }
        let panel = NSPanel(contentRect: window.frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        // Otherwise the cover lingers for a quarter of a second after closing and takes the next click.
        panel.animationBehavior = .none
        // A clear window lets clicks through unless this is set explicitly.
        panel.ignoresMouseEvents = false
        panel.collectionBehavior = [.fullScreenAuxiliary, .ignoresCycle]
        panel.level = window.level
        panel.order(.above, relativeTo: Int(windowID))
        self.panel = panel
    }

    /// A click brings the window to the front of its level, which would put it above the cover.
    func stayAboveClickedWindow(_ windowID: CGWindowID) {
        guard let panel, let window = ScrollTarget.window(windowID) else { return }
        panel.level = NSWindow.Level(rawValue: max(panel.level.rawValue, window.level.rawValue + 1))
    }

    func follow(_ frame: NSRect) {
        if let panel, panel.frame != frame { panel.setFrame(frame, display: false) }
    }

    func hide() {
        panel?.close()
        panel = nil
    }
}
