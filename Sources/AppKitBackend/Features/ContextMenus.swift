import AppKit
@_spi(Backends) import SwiftCrossUI

extension AppKitBackend: BackendFeatures.ContextMenus {
    public func createContextMenuTarget(wrapping child: Widget) -> Widget {
        let container = NSContextMenuContainer()
        container.addSubview(child)
        child.translatesAutoresizingMaskIntoConstraints = false
        child.leadingAnchor.constraint(equalTo: container.leadingAnchor).isActive = true
        child.topAnchor.constraint(equalTo: container.topAnchor).isActive = true
        return container
    }

    public func updateContextMenuTarget(
        _ contextMenuTarget: Widget,
        content: @escaping @MainActor () -> ResolvedMenu,
        environment: EnvironmentValues
    ) {
        let container = contextMenuTarget as! NSContextMenuContainer
        guard environment.isEnabled else {
            container.makeMenu = nil
            return
        }
        container.makeMenu = {
            let menu = NSMenu()
            menu.appearance = environment.colorScheme.nsAppearance
            menu.items = content().items.map { Self.renderMenuItem($0, environment: environment) }
            return menu
        }
    }
}

/// Builds its menu when it's right-clicked (or control-clicked). A click on
/// a view inside it with no menu of its own comes here too, through the
/// responder chain.
final class NSContextMenuContainer: NSView {
    var makeMenu: (@MainActor () -> NSMenu)?

    override func menu(for event: NSEvent) -> NSMenu? {
        makeMenu?() ?? super.menu(for: event)
    }
}
