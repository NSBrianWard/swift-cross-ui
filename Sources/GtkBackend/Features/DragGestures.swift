import CGtk
import Gtk
@_spi(Backends) import SwiftCrossUI

extension GtkBackend: BackendFeatures.DragGestures {
    public func createDragGestureTarget(wrapping child: Widget) -> Widget {
        child.addEventController(DragTracker())
        return child
    }

    public func updateDragGestureTarget(
        _ dragGestureTarget: Widget,
        environment: EnvironmentValues,
        minimumDistance: Double,
        onChanged: @escaping (DragGestureValue) -> Void,
        onEnded: @escaping (DragGestureValue) -> Void
    ) {
        guard let tracker = dragGestureTarget.eventControllers.lazy.compactMap({ $0 as? DragTracker }).first else { return }
        // Only the actions change on updates; where the drag started stays
        // with the tracker (a view updates mid-drag, when a press selects).
        tracker.isEnabled = environment.isEnabled
        tracker.minimumDistance = minimumDistance
        tracker.onChanged = onChanged
        tracker.onEnded = onEnded
    }
}

/// A drag gesture that keeps where the drag started for as long as it lasts.
final class DragTracker: GestureDrag {
    var isEnabled = true
    var minimumDistance = 4.0
    var onChanged: ((DragGestureValue) -> Void)?
    var onEnded: ((DragGestureValue) -> Void)?
    private var start = SIMD2<Double>(0, 0)
    private var dragging = false

    override func registerSignals() {
        super.registerSignals()
        dragBegin = { tracker, x, y in
            guard let tracker = tracker as? DragTracker else { return }
            tracker.start = SIMD2(x, y)
            tracker.dragging = false
        }
        dragUpdate = { tracker, dx, dy in
            guard let tracker = tracker as? DragTracker, tracker.isEnabled else { return }
            if !tracker.dragging, (dx * dx + dy * dy).squareRoot() >= tracker.minimumDistance { tracker.dragging = true }
            if tracker.dragging {
                tracker.onChanged?(DragGestureValue(startLocation: tracker.start, location: tracker.start + SIMD2(dx, dy)))
            }
        }
        dragEnd = { tracker, dx, dy in
            guard let tracker = tracker as? DragTracker, tracker.isEnabled, tracker.dragging else { return }
            tracker.dragging = false
            tracker.onEnded?(DragGestureValue(startLocation: tracker.start, location: tracker.start + SIMD2(dx, dy)))
        }
    }
}
