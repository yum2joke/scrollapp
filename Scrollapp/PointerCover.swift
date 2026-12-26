import AppKit

/// Clear windows over every screen that keep other apps and the Dock from noticing the pointer.
/// Otherwise they set their own cursor whenever it moves, and the scroll cursor flickers.
/// Clicks land here too, so they only stop auto-scroll.
@MainActor
final class PointerCover {
    private var panels: [NSPanel] = []

    var isShown: Bool { !panels.isEmpty }

    func show() {
        hide()
        panels = NSScreen.screens.map { screen in
            let panel = NSPanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
            panel.isReleasedWhenClosed = false
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.level = .statusBar
            panel.hidesOnDeactivate = false
            // A clear window lets clicks through unless this is set explicitly.
            panel.ignoresMouseEvents = false
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            panel.orderFrontRegardless()
            return panel
        }
    }

    func hide() {
        panels.forEach { $0.close() }
        panels = []
    }
}
