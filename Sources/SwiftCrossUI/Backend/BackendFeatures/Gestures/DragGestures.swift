/// Where a drag started and where it is now, in the dragged view's own
/// coordinates (points from its top left).
public struct DragGestureValue: Sendable, Hashable {
    /// Where the pointer went down.
    public var startLocation: SIMD2<Double>
    /// Where the pointer is now.
    public var location: SIMD2<Double>

    /// How far the pointer has moved since it went down.
    public var translation: SIMD2<Double> { location - startLocation }

    public init(startLocation: SIMD2<Double>, location: SIMD2<Double>) {
        self.startLocation = startLocation
        self.location = location
    }
}

extension BackendFeatures {
    /// Backend methods for drag gestures: the pointer pressed on a view and
    /// moved, with its position reported as it moves and when it's released.
    ///
    /// These are used by ``View/onDragGesture(minimumDistance:onChanged:onEnded:)``.
    @MainActor
    public protocol DragGestures: Core {
        /// Wraps a view in a container that tracks drags that start on it.
        func createDragGestureTarget(wrapping child: Widget) -> Widget

        /// Updates the drag gesture target's actions.
        ///
        /// - Parameters:
        ///   - dragGestureTarget: The target to update.
        ///   - environment: The current environment.
        ///   - minimumDistance: How far the pointer must move (in points)
        ///     before the drag begins; a shorter press is a click.
        ///   - onChanged: Called as the pointer moves during the drag.
        ///   - onEnded: Called when the pointer is released after a drag.
        func updateDragGestureTarget(
            _ dragGestureTarget: Widget,
            environment: EnvironmentValues,
            minimumDistance: Double,
            onChanged: @escaping (DragGestureValue) -> Void,
            onEnded: @escaping (DragGestureValue) -> Void
        )
    }
}
