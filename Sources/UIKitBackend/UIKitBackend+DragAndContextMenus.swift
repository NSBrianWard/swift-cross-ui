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

final class DraggableWidget: ContainerWidget {
    var minimumDistance = 4.0
    var onChanged: ((DragGestureValue) -> Void)?
    var onEnded: ((DragGestureValue) -> Void)?
    private var start: SIMD2<Double>?
    private var dragging = false

    override init(child: some WidgetProtocol) {
        super.init(child: child)
        let recognizer = UIPanGestureRecognizer(target: self, action: #selector(pan(_:)))
        // Taps still go to the views inside.
        recognizer.cancelsTouchesInView = false
        child.view.addGestureRecognizer(recognizer)
    }

    @objc private func pan(_ recognizer: UIPanGestureRecognizer) {
        let p = recognizer.location(in: child.view)
        let location = SIMD2(Double(p.x), Double(p.y))
        switch recognizer.state {
            case .began:
                let moved = recognizer.translation(in: child.view)
                start = location - SIMD2(Double(moved.x), Double(moved.y))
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
}

#if os(iOS) || os(visionOS)
    extension UIKitBackend: BackendFeatures.ContextMenus {
        public func createContextMenuTarget(wrapping child: Widget) -> Widget {
            ContextMenuWidget(child: child)
        }

        public func updateContextMenuTarget(
            _ contextMenuTarget: Widget,
            content: ResolvedMenu,
            environment: EnvironmentValues
        ) {
            let wrapper = contextMenuTarget as! ContextMenuWidget
            wrapper.menu = environment.isEnabled
                ? UIKitBackend.buildMenu(content: content, label: "", environment: environment)
                : nil
        }
    }

    /// Shows its menu on a long press, or a right-click with a pointer.
    final class ContextMenuWidget: ContainerWidget, UIContextMenuInteractionDelegate {
        var menu: UIMenu?

        override init(child: some WidgetProtocol) {
            super.init(child: child)
            child.view.addInteraction(UIContextMenuInteraction(delegate: self))
        }

        func contextMenuInteraction(
            _ interaction: UIContextMenuInteraction,
            configurationForMenuAtLocation location: CGPoint
        ) -> UIContextMenuConfiguration? {
            guard let menu else { return nil }
            return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { _ in menu }
        }
    }
#endif
