import UIKit
@_spi(Backends) import SwiftCrossUI

extension UIKitBackend: BackendFeatures.DragGestures {
    public func createDragGestureTarget(wrapping child: Widget) -> Widget {
        DraggableWidget(child: child)
    }

    public func updateDragGestureTarget(
        _ dragGestureTarget: Widget,
        environment: EnvironmentValues,
        minimumDistance: Double,
        onChanged: @escaping (DragGestureValue) -> Void,
        onEnded: @escaping (DragGestureValue) -> Void
    ) {
        let wrapper = dragGestureTarget as! DraggableWidget
        wrapper.minimumDistance = minimumDistance
        wrapper.onChanged = environment.isEnabled ? onChanged : nil
        wrapper.onEnded = environment.isEnabled ? onEnded : nil
    }
}

/// Reports drags. A finger picks the view up with a short press first, as
/// lists on iOS do, so a plain swipe still scrolls and a long press still
/// opens a context menu; a mouse or trackpad drags straight away.
final class DraggableWidget: ContainerWidget, UIGestureRecognizerDelegate {
    var minimumDistance = 4.0
    var onChanged: ((DragGestureValue) -> Void)?
    var onEnded: ((DragGestureValue) -> Void)?
    private var start: SIMD2<Double>?
    private var dragging = false

    override init(child: some WidgetProtocol) {
        super.init(child: child)
        #if os(tvOS)
            let pan = UIPanGestureRecognizer(target: self, action: #selector(track(_:)))
            pan.cancelsTouchesInView = false
            child.view.addGestureRecognizer(pan)
        #else
            let press = UILongPressGestureRecognizer(target: self, action: #selector(track(_:)))
            press.minimumPressDuration = 0.2
            press.allowableMovement = 10
            // Taps still go to the views inside.
            press.cancelsTouchesInView = false
            press.allowedTouchTypes = [
                NSNumber(value: UITouch.TouchType.direct.rawValue),
                NSNumber(value: UITouch.TouchType.pencil.rawValue),
            ]
            press.delegate = self
            child.view.addGestureRecognizer(press)

            let pointer = UIPanGestureRecognizer(target: self, action: #selector(track(_:)))
            pointer.cancelsTouchesInView = false
            pointer.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.indirectPointer.rawValue)]
            pointer.delegate = self
            child.view.addGestureRecognizer(pointer)
        #endif
    }

    @objc private func track(_ recognizer: UIGestureRecognizer) {
        let p = recognizer.location(in: child.view)
        let location = SIMD2(Double(p.x), Double(p.y))
        switch recognizer.state {
            case .began:
                if let pan = recognizer as? UIPanGestureRecognizer {
                    let moved = pan.translation(in: child.view)
                    start = location - SIMD2(Double(moved.x), Double(moved.y))
                } else {
                    start = location
                    // Picked up: stop the list scrolling under the finger.
                    stopScrolling()
                    #if os(iOS)
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    #endif
                }
                dragging = false
                fallthrough
            case .changed:
                guard let start else { return }
                let value = DragGestureValue(startLocation: start, location: location)
                let t = value.translation
                if !dragging, (t.x * t.x + t.y * t.y).squareRoot() >= minimumDistance { dragging = true }
                if dragging { onChanged?(value) }
            case .ended, .cancelled, .failed:
                if dragging, let start { onEnded?(DragGestureValue(startLocation: start, location: location)) }
                start = nil
                dragging = false
            default:
                break
        }
    }

    /// Cancels the enclosing scroll view's pan for the rest of this touch.
    private func stopScrolling() {
        var view = child.view.superview
        while let current = view {
            if let scrollView = current as? UIScrollView {
                scrollView.panGestureRecognizer.isEnabled = false
                scrollView.panGestureRecognizer.isEnabled = true
                return
            }
            view = current.superview
        }
    }

    // A context menu's own long press still works alongside the drag's (it
    // shows when the finger stays still; moving cancels it).
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
        true
    }
}

#if os(iOS) || os(visionOS)
    extension UIKitBackend: BackendFeatures.ContextMenus {
        public func createContextMenuTarget(wrapping child: Widget) -> Widget {
            ContextMenuWidget(child: child)
        }

        public func updateContextMenuTarget(
            _ contextMenuTarget: Widget,
            content: @escaping @MainActor () -> ResolvedMenu,
            environment: EnvironmentValues
        ) {
            let wrapper = contextMenuTarget as! ContextMenuWidget
            wrapper.makeMenu = environment.isEnabled
                ? { UIKitBackend.buildMenu(content: content(), label: "", environment: environment) }
                : nil
        }
    }

    /// Shows its menu on a long press, or a right-click with a pointer.
    final class ContextMenuWidget: ContainerWidget, UIContextMenuInteractionDelegate {
        /// Makes the menu when it's about to show.
        var makeMenu: (@MainActor () -> UIMenu)?

        override init(child: some WidgetProtocol) {
            super.init(child: child)
            child.view.addInteraction(UIContextMenuInteraction(delegate: self))
        }

        func contextMenuInteraction(
            _ interaction: UIContextMenuInteraction,
            configurationForMenuAtLocation location: CGPoint
        ) -> UIContextMenuConfiguration? {
            guard let makeMenu else { return nil }
            let menu = makeMenu()
            return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { _ in menu }
        }
    }
#endif
