import AppKit
@_spi(Backends) import SwiftCrossUI

extension AppKitBackend: BackendFeatures.DragGestures {
    public func createDragGestureTarget(wrapping child: Widget) -> Widget {
        let container = NSDragGestureTarget()
        container.addSubview(child)
        child.translatesAutoresizingMaskIntoConstraints = false
        child.leadingAnchor.constraint(equalTo: container.leadingAnchor).isActive = true
        child.topAnchor.constraint(equalTo: container.topAnchor).isActive = true
        return container
    }

    public func updateDragGestureTarget(
        _ dragGestureTarget: Widget,
        environment: EnvironmentValues,
        minimumDistance: Double,
        onChanged: @escaping (DragGestureValue) -> Void,
        onEnded: @escaping (DragGestureValue) -> Void
    ) {
        let target = dragGestureTarget as! NSDragGestureTarget
        target.isEnabled = environment.isEnabled
        target.minimumDistance = minimumDistance
        target.onChanged = onChanged
        target.onEnded = onEnded
    }
}

/// Tracks drags that start on it or its subviews with a pan recognizer, so
/// clicks that don't move still reach the views inside.
final class NSDragGestureTarget: NSView {
    var isEnabled = true
    var minimumDistance = 4.0
    var onChanged: ((DragGestureValue) -> Void)?
    var onEnded: ((DragGestureValue) -> Void)?

    private var start: SIMD2<Double>?
    private var dragging = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        let recognizer = NSPanGestureRecognizer(target: self, action: #selector(pan(_:)))
        // Clicks still go to the views inside.
        recognizer.delaysPrimaryMouseButtonEvents = false
        addGestureRecognizer(recognizer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) isn't supported") }

    private func point(_ recognizer: NSGestureRecognizer) -> SIMD2<Double> {
        let p = recognizer.location(in: self)
        return SIMD2(Double(p.x), Double(isFlipped ? p.y : bounds.height - p.y))
    }

    @objc private func pan(_ recognizer: NSPanGestureRecognizer) {
        guard isEnabled else { return }
        let location = point(recognizer)
        switch recognizer.state {
            case .began:
                // The recognizer begins after the pointer has moved a little:
                // where it went down is where it is less how far it's gone.
                let moved = recognizer.translation(in: self)
                start = location - SIMD2(Double(moved.x), Double(isFlipped ? moved.y : -moved.y))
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
