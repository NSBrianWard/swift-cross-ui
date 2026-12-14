import CGtk
import Gtk
@_spi(Backends) import SwiftCrossUI

extension GtkBackend: BackendFeatures.DragGestures {
    public func createDragGestureTarget(wrapping child: Widget) -> Widget {
        child.addEventController(GestureDrag())
        return child
    }

    public func updateDragGestureTarget(
        _ dragGestureTarget: Widget,
        environment: EnvironmentValues,
        minimumDistance: Double,
        onChanged: @escaping (DragGestureValue) -> Void,
        onEnded: @escaping (DragGestureValue) -> Void
    ) {
        guard let gesture = dragGestureTarget.eventControllers.lazy.compactMap({ $0 as? GestureDrag }).first else { return }
        var start = SIMD2<Double>(0, 0)
        var dragging = false
        gesture.dragBegin = { _, x, y in
            start = SIMD2(x, y)
            dragging = false
        }
        gesture.dragUpdate = { _, dx, dy in
            guard environment.isEnabled else { return }
            if !dragging, (dx * dx + dy * dy).squareRoot() >= minimumDistance { dragging = true }
            if dragging { onChanged(DragGestureValue(startLocation: start, location: start + SIMD2(dx, dy))) }
        }
        gesture.dragEnd = { _, dx, dy in
            guard environment.isEnabled, dragging else { return }
            dragging = false
            onEnded(DragGestureValue(startLocation: start, location: start + SIMD2(dx, dy)))
        }
    }
}
