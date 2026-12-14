extension View {
    /// Adds a menu shown when this view is right-clicked (or long-pressed
    /// on a touch screen). Takes the same items as ``Menu``: buttons,
    /// toggles, dividers and submenus.
    @MainActor
    public func contextMenu(@ViewBuilder items: () -> some View) -> some View {
        ContextMenuModifier(body: TupleView1(self), items: items()._asMenuItems)
    }
}

struct ContextMenuModifier<Content: View>: TypeSafeView {
    typealias Children = TupleView1<Content>.Children

    var body: TupleView1<Content>
    var items: [MenuItem]

    func children<Backend: BaseAppBackend>(
        backend: Backend,
        snapshots: [ViewGraphSnapshotter.NodeSnapshot]?,
        environment: EnvironmentValues
    ) -> Children {
        body.children(backend: backend, snapshots: snapshots, environment: environment)
    }

    @CastBackend<BackendFeatures.ContextMenus>(returnsWidget: true)
    func asWidget<Backend: BaseAppBackend>(
        _ children: Children,
        backend: Backend
    ) -> Backend.Widget {
        backend.createContextMenuTarget(wrapping: children.child0.widget.into())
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

    @CastBackend<BackendFeatures.ContextMenus>
    func commit<Backend: BaseAppBackend>(
        _ widget: Backend.Widget,
        children: TupleView1<Content>.Children,
        layout: ViewLayoutResult,
        environment: EnvironmentValues,
        backend: Backend
    ) {
        let size = children.child0.commit().size
        backend.setSize(of: widget, to: size.vector)
        let items = items
        backend.updateContextMenuTarget(widget, content: { Menu.resolve(items: items) }, environment: environment)
    }
}
