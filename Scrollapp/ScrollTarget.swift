// Targeted scroll delivery adapted from LinearMouse's AutoScrollScrollTarget.swift
// (https://github.com/linearmouse/linearmouse), used under this license:
//
// MIT License
//
// Copyright (c) 2021-2024 LinearMouse
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

import AppKit

/// Sends events to the window where auto-scroll started, wherever the pointer is.
struct ScrollTarget: Equatable {
    let pid: pid_t
    let windowID: CGWindowID
    // Both points use a top-left origin.
    let location: CGPoint
    let windowLocation: CGPoint

    private typealias SetWindowLocation = @convention(c) (CGEvent, CGPoint) -> Void

    // These have no public API. AppKit drops an event sent to a process without them.
    private static let setWindowLocation = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGEventSetWindowLocation")
        .map { unsafeBitCast($0, to: SetWindowLocation.self) }
    private static let windowNumberField = CGEventField(rawValue: 51)

    static func resolve(windowNumber: Int, at point: NSPoint) -> ScrollTarget? {
        guard setWindowLocation != nil, windowNumberField != nil,
              let primaryScreen = NSScreen.screens.first,
              let window = window(CGWindowID(windowNumber)), window.pid != getpid() else { return nil }

        let location = CGPoint(x: point.x, y: primaryScreen.frame.maxY - point.y)
        return ScrollTarget(pid: window.pid, windowID: CGWindowID(windowNumber), location: location,
                            windowLocation: CGPoint(x: point.x - window.frame.minX, y: window.frame.maxY - point.y))
    }

    /// The window's current state, or nil when it isn't on screen.
    static func window(_ windowID: CGWindowID) -> (pid: pid_t, frame: NSRect, level: NSWindow.Level)? {
        guard let info = (CGWindowListCopyWindowInfo(.optionIncludingWindow, windowID) as? [[String: Any]])?.first,
              info[kCGWindowIsOnscreen as String] as? Bool == true,
              let pid = info[kCGWindowOwnerPID as String] as? pid_t,
              let level = info[kCGWindowLayer as String] as? Int,
              let boundsInfo = info[kCGWindowBounds as String] as? NSDictionary,
              let bounds = CGRect(dictionaryRepresentation: boundsInfo),
              let primaryScreen = NSScreen.screens.first else { return nil }
        let frame = NSRect(x: bounds.minX, y: primaryScreen.frame.maxY - bounds.maxY,
                           width: bounds.width, height: bounds.height)
        return (pid, frame, NSWindow.Level(rawValue: level))
    }

    func address(_ event: CGEvent) {
        guard let setWindowLocation = Self.setWindowLocation, let windowNumberField = Self.windowNumberField else { return }
        event.location = location
        setWindowLocation(event, windowLocation)
        for field in [windowNumberField, .mouseEventWindowUnderMousePointer,
                      .mouseEventWindowUnderMousePointerThatCanHandleThisEvent] {
            event.setIntegerValueField(field, value: Int64(windowID))
        }
    }
}
