/// Shows one of several views, chosen by a key, and keeps the views for the
/// other keys alive (hidden) once they've been shown.
///
/// An `if` or `switch` throws a view's widgets and state away when it
/// changes case, and builds the new case from nothing: for a large panel,
/// such as one tab of an inspector, building and inserting hundreds of
/// native widgets dominates the cost of switching. `KeepAlive` builds each
/// key's view the first time it's selected, then hides and shows it, so
/// switching back costs one layout pass, and its state (such as text being
/// edited) survives.
///
/// Hidden views are not laid out when the parent updates; one is brought up
/// to date when it's selected again. They keep observing their own state, so
/// keep the number of keys small (tabs, not list rows).
public struct KeepAlive<Key: Hashable, Content: View>: View {
    public var body = EmptyView()

    var selection: Key
    var content: (Key) -> Content

    /// - Parameters:
    ///   - selection: The key whose view is shown.
    ///   - content: The view for a key.
    public init(selection: Key, @ViewBuilder content: @escaping (Key) -> Content) {
        self.selection = selection
        self.content = content
    }
}

extension KeepAlive: TypeSafeView {
    typealias Children = KeepAliveChildren<Key, Content>

    func children<Backend: BaseAppBackend>(
        backend: Backend,
        snapshots: [ViewGraphSnapshotter.NodeSnapshot]?,
        environment: EnvironmentValues
    ) -> Children {
        let children = Children()
        children.node(
            for: selection,
            view: content(selection),
            backend: backend,
            snapshot: snapshots?.first,
            environment: environment
        )
        return children
    }

    func asWidget<Backend: BaseAppBackend>(
        _ children: Children,
        backend: Backend
    ) -> Backend.Widget {
        backend.createContainer()
    }

    func computeLayout<Backend: BaseAppBackend>(
        _ widget: Backend.Widget,
        children: Children,
        proposedSize: ProposedViewSize,
        environment: EnvironmentValues,
        backend: Backend
    ) -> ViewLayoutResult {
        let view = content(selection)
        let node = children.node(
            for: selection,
            view: view,
            backend: backend,
            snapshot: nil,
            environment: environment
        )
        children.selection = selection
        return node.computeLayout(
            with: view,
            proposedSize: proposedSize,
            environment: environment.with(\.keepAliveGate, children.gate(for: selection))
        )
    }

    func commit<Backend: BaseAppBackend>(
        _ widget: Backend.Widget,
        children: Children,
        layout: ViewLayoutResult,
        environment: EnvironmentValues,
        backend: Backend
    ) {
        children.commit(container: widget, backend: backend)
        backend.setSize(of: widget, to: layout.size.vector)
    }
}

/// Whether one of a ``KeepAlive``'s views is shown. Views below a hidden one
/// skip the updates their own state changes cause; it's laid out again,
/// with everything that changed, when it's shown.
@MainActor
final class KeepAliveGate: Sendable {
    var isVisible = true
}

final class KeepAliveChildren<Key: Hashable, Content: View>: ViewGraphNodeChildren {
    /// Each key's node, in the order they were first shown.
    private var nodes: [(key: Key, node: AnyViewGraphNode<Content>, gate: KeepAliveGate)] = []
    /// Keys whose widgets aren't in the container yet.
    private var pendingInsertion: [Key] = []
    /// The key whose view is shown.
    var selection: Key?
    /// The key shown at the last commit.
    private var shown: Key?

    var widgets: [AnyWidget] {
        nodes.map { $0.node.widget }
    }

    var erasedNodes: [ErasedViewGraphNode] {
        nodes.map { ErasedViewGraphNode(wrapping: $0.node) }
    }

    func gate(for key: Key) -> KeepAliveGate? {
        nodes.first { $0.key == key }?.gate
    }

    /// The node for a key, made (and queued for insertion) if it's new.
    @discardableResult
    func node<Backend: BaseAppBackend>(
        for key: Key,
        view: Content,
        backend: Backend,
        snapshot: ViewGraphSnapshotter.NodeSnapshot?,
        environment: EnvironmentValues
    ) -> AnyViewGraphNode<Content> {
        if let existing = nodes.first(where: { $0.key == key }) {
            return existing.node
        }
        let node = AnyViewGraphNode(
            for: view,
            backend: backend,
            snapshot: snapshot,
            environment: environment
        )
        nodes.append((key, node, KeepAliveGate()))
        pendingInsertion.append(key)
        selection = selection ?? key
        return node
    }

    func commit<Backend: BaseAppBackend>(container: Backend.Widget, backend: Backend) {
        let visibility = backend as? any BackendFeatures.ViewVisibility

        if visibility != nil {
            // Every node's widget stays in the container; the hidden ones
            // are hidden.
            for key in pendingInsertion {
                guard let index = nodes.firstIndex(where: { $0.key == key }) else { continue }
                backend.insert(nodes[index].node.widget.into(), into: container, at: index)
            }
            pendingInsertion = []
        } else if shown != selection || !pendingInsertion.isEmpty {
            // Only the shown node's widget is in the container.
            pendingInsertion = []
            backend.removeAllChildren(of: container)
            if let index = nodes.firstIndex(where: { $0.key == selection }) {
                backend.insert(nodes[index].node.widget.into(), into: container, at: 0)
            }
        }

        for (index, entry) in nodes.enumerated() {
            let isSelected = entry.key == selection
            entry.gate.isVisible = isSelected
            if let visibility {
                setVisibility(on: visibility, widget: entry.node.widget, visible: isSelected)
            }
            if isSelected {
                backend.setPosition(
                    ofChildAt: visibility != nil ? index : 0,
                    in: container,
                    to: .zero
                )
                _ = entry.node.commit()
            }
        }
        shown = selection
    }

    private func setVisibility<B: BackendFeatures.ViewVisibility>(
        on backend: B,
        widget: AnyWidget,
        visible: Bool
    ) {
        backend.setVisibility(of: widget.into(), visible: visible)
    }
}
