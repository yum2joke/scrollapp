import AppKit

/// Keeps the Dock from noticing the pointer, because it would replace the scroll cursor with its own.
/// Clicks over the Dock then only stop auto-scroll. A Dock that hides automatically is not covered.
@MainActor
final class DockCover {
    private var panels: [NSPanel] = []

    func show() {
        hide()
        panels = NSScreen.screens.flatMap { Self.dockFrames(screen: $0.frame, visible: $0.visibleFrame) }.map { frame in
            let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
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

    static func dockFrames(screen: NSRect, visible: NSRect) -> [NSRect] {
        // A hidden Dock can still leave a strip a few points wide.
        let minimumThickness: CGFloat = 10
        return [
            NSRect(x: screen.minX, y: screen.minY, width: screen.width, height: visible.minY - screen.minY),
            NSRect(x: screen.minX, y: screen.minY, width: visible.minX - screen.minX, height: visible.maxY - screen.minY),
            NSRect(x: visible.maxX, y: screen.minY, width: screen.maxX - visible.maxX, height: visible.maxY - screen.minY)
        ].filter { min($0.width, $0.height) >= minimumThickness }
    }
}
