import AppKit
@_spi(Backends) import SwiftCrossUI

extension AppKitBackend: BackendFeatures.ContextMenus {
    public func createContextMenuTarget(wrapping child: Widget) -> Widget {
        let container = NSView()
        container.addSubview(child)
        child.translatesAutoresizingMaskIntoConstraints = false
        child.leadingAnchor.constraint(equalTo: container.leadingAnchor).isActive = true
        child.topAnchor.constraint(equalTo: container.topAnchor).isActive = true
        // AppKit shows a view's menu on right-click (and control-click); a
        // right-click on a view inside it that has no menu of its own comes
        // here.
        container.menu = NSMenu()
        return container
    }

    public func updateContextMenuTarget(
        _ contextMenuTarget: Widget,
        content: ResolvedMenu,
        environment: EnvironmentValues
    ) {
        guard environment.isEnabled else {
            contextMenuTarget.menu = nil
            return
        }
        let menu = contextMenuTarget.menu ?? NSMenu()
        menu.appearance = environment.colorScheme.nsAppearance
        menu.items = content.items.map { Self.renderMenuItem($0, environment: environment) }
        contextMenuTarget.menu = menu
    }
}
