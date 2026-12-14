import Foundation
@_spi(Backends) import SwiftCrossUI
import UWP
import WinAppSDK
import WinUI
@preconcurrency import WindowsFoundation

extension WinUIBackend: BackendFeatures.DragGestures {
    public func createDragGestureTarget(wrapping child: Widget) -> Widget {
        let target = DragGestureTarget()
        insert(child, into: target, at: 0)
        target.child = child

        // A transparent background, so the whole area is hit tested.
        let brush = SolidColorBrush()
        brush.color = UWP.Color(a: 0, r: 0, g: 0, b: 0)
        target.background = brush

        target.pointerPressed.addHandler { [weak target] _, args in
            guard let target, let args, let point = try? args.getCurrentPoint(target),
                  point.properties?.isLeftButtonPressed == true else { return }
            target.start = SIMD2(Double(point.position.x), Double(point.position.y))
            target.dragging = false
            // Keep getting moves while the pointer is outside the target.
            _ = try? target.capturePointer(args.pointer)
        }
        target.pointerMoved.addHandler { [weak target] _, args in
            guard let target, let start = target.start, let args, let point = try? args.getCurrentPoint(target) else { return }
            let location = SIMD2(Double(point.position.x), Double(point.position.y))
            let value = DragGestureValue(startLocation: start, location: location)
            let t = value.translation
            if !target.dragging, (t.x * t.x + t.y * t.y).squareRoot() >= target.minimumDistance { target.dragging = true }
            if target.dragging { target.onChanged?(value) }
        }
        target.pointerReleased.addHandler { [weak target] _, args in
            guard let target, let start = target.start else { return }
            defer {
                target.start = nil
                target.dragging = false
                if let args { try? target.releasePointerCapture(args.pointer) }
            }
            guard target.dragging, let args, let point = try? args.getCurrentPoint(target) else { return }
            target.onEnded?(DragGestureValue(startLocation: start, location: SIMD2(Double(point.position.x), Double(point.position.y))))
        }
        target.pointerCaptureLost.addHandler { [weak target] _, _ in
            target?.start = nil
            target?.dragging = false
        }
        return target
    }

    public func updateDragGestureTarget(
        _ dragGestureTarget: Widget,
        environment: EnvironmentValues,
        minimumDistance: Double,
        onChanged: @escaping (DragGestureValue) -> Void,
        onEnded: @escaping (DragGestureValue) -> Void
    ) {
        let target = dragGestureTarget as! DragGestureTarget
        target.minimumDistance = minimumDistance
        target.onChanged = environment.isEnabled ? onChanged : nil
        target.onEnded = environment.isEnabled ? onEnded : nil
    }
}

extension WinUIBackend: BackendFeatures.ContextMenus {
    public func createContextMenuTarget(wrapping child: Widget) -> Widget {
        let target = ContextMenuTarget()
        insert(child, into: target, at: 0)
        target.child = child
        let brush = SolidColorBrush()
        brush.color = UWP.Color(a: 0, r: 0, g: 0, b: 0)
        target.background = brush
        return target
    }

    public func updateContextMenuTarget(
        _ contextMenuTarget: Widget,
        content: @escaping @MainActor () -> ResolvedMenu,
        environment: EnvironmentValues
    ) {
        let target = contextMenuTarget as! ContextMenuTarget
        guard environment.isEnabled else {
            target.contextFlyout = nil
            target.makeContent = nil
            target.menu = nil
            return
        }
        target.makeContent = content
        target.environment = environment
        // WinUI shows an element's context flyout on right-click, a long
        // touch press, or the keyboard's menu key, each of which raises
        // ContextRequested first: the items are made then. (Made in the
        // flyout's Opening event, they come too late to be measured, and
        // the menu shows empty.)
        guard target.menu == nil else { return }
        let menu = createPopoverMenu()
        // Kept by the target: XAML holds the flyout itself, not this Swift
        // wrapper, so a weak reference to it would be gone by the time it's
        // needed (and the menu would show empty).
        target.menu = menu
        target.contextRequested.addHandler { [weak self, weak target] _, _ in
            guard let self, let target, let menu = target.menu, let makeContent = target.makeContent,
                  let environment = target.environment else { return }
            self.updatePopoverMenu(menu, content: makeContent(), environment: environment)
        }
        target.contextFlyout = menu
    }
}

final class DragGestureTarget: WinUI.Canvas {
    var child: WinUI.FrameworkElement?
    var minimumDistance = 4.0
    var onChanged: ((DragGestureValue) -> Void)?
    var onEnded: ((DragGestureValue) -> Void)?
    var start: SIMD2<Double>?
    var dragging = false
}

final class ContextMenuTarget: WinUI.Canvas {
    var child: WinUI.FrameworkElement?
    var makeContent: (@MainActor () -> ResolvedMenu)?
    var environment: EnvironmentValues?
    var menu: MenuFlyout?
}
