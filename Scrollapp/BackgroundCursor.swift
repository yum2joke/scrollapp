import AppKit
import Darwin

/// Changes the pointer's shape while another app is active.
/// The pointer is never hidden, so a failure leaves a normal pointer instead of none.
@MainActor
final class BackgroundCursor {
    private typealias Connection = @convention(c) () -> Int32
    private typealias SetProperty = @convention(c) (Int32, Int32, CFString, CFTypeRef) -> Int32

    private let graphics: UnsafeMutableRawPointer
    private let connection: Int32
    private let setProperty: SetProperty
    private let property = "SetsCursorInBackground" as CFString

    init?() {
        guard let graphics = dlopen("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics", RTLD_LAZY) else {
            return nil
        }
        guard let connection = dlsym(graphics, "_CGSDefaultConnection"),
              let setProperty = dlsym(graphics, "CGSSetConnectionProperty") else {
            dlclose(graphics)
            return nil
        }
        self.graphics = graphics
        self.connection = unsafeBitCast(connection, to: Connection.self)()
        self.setProperty = unsafeBitCast(setProperty, to: SetProperty.self)
        guard self.setProperty(self.connection, self.connection, property, kCFBooleanTrue) == 0 else { return nil }
    }

    func restore() {
        NSCursor.arrow.set()
        _ = setProperty(connection, connection, property, kCFBooleanFalse)
    }

    deinit {
        dlclose(graphics)
    }
}
