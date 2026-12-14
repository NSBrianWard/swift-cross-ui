extension View {
    /// Adds actions for dragging this view: the pointer pressed on it and
    /// moved at least `minimumDistance` points. Locations are in the view's
    /// own coordinates.
    ///
    /// A press that moves less than `minimumDistance` isn't a drag, so taps
    /// and clicks on the view still work.
    public func onDragGesture(
        minimumDistance: Double = 4,
        onChanged: @escaping (DragGestureValue) -> Void,
        onEnded: @escaping (DragGestureValue) -> Void = { _ in }
    ) -> some View {
        OnDragGestureModifier(
            body: TupleView1(self),
            minimumDistance: minimumDistance,
            onChanged: onChanged,
            onEnded: onEnded
        )
    }
}

struct OnDragGestureModifier<Content: View>: TypeSafeView {
    typealias Children = TupleView1<Content>.Children

    var body: TupleView1<Content>
    var minimumDistance: Double
    var onChanged: (DragGestureValue) -> Void
    var onEnded: (DragGestureValue) -> Void

    func children<Backend: BaseAppBackend>(
        backend: Backend,
        snapshots: [ViewGraphSnapshotter.NodeSnapshot]?,
        environment: EnvironmentValues
    ) -> Children {
        body.children(backend: backend, snapshots: snapshots, environment: environment)
    }

    @CastBackend<BackendFeatures.DragGestures>(returnsWidget: true)
    func asWidget<Backend: BaseAppBackend>(
        _ children: Children,
        backend: Backend
    ) -> Backend.Widget {
        backend.createDragGestureTarget(wrapping: children.child0.widget.into())
    }

    func computeLayout<Backend: BaseAppBackend>(
        _ widget: Backend.Widget,
        children: Children,
        proposedSize: ProposedViewSize,
        environment: EnvironmentValues,
        backend: Backend
    ) -> ViewLayoutResult {
        children.child0.computeLayout(with: body.view0, proposedSize: proposedSize, environment: environment)
    }

    @CastBackend<BackendFeatures.DragGestures>
    func commit<Backend: BaseAppBackend>(
        _ widget: Backend.Widget,
        children: TupleView1<Content>.Children,
        layout: ViewLayoutResult,
        environment: EnvironmentValues,
        backend: Backend
    ) {
        let size = children.child0.commit().size
        backend.setSize(of: widget, to: size.vector)
        backend.updateDragGestureTarget(
            widget,
            environment: environment,
            minimumDistance: minimumDistance,
            onChanged: onChanged,
            onEnded: onEnded
        )
    }
}
