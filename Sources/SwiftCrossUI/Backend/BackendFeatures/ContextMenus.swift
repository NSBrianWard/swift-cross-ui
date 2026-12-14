extension BackendFeatures {
    /// Backend methods for context menus: a menu shown when a view is
    /// right-clicked (or long-pressed on touch screens).
    ///
    /// These are used by ``View/contextMenu(items:)``.
    @MainActor
    public protocol ContextMenus: Core {
        /// Wraps a view in a container that can show a context menu.
        func createContextMenuTarget(wrapping child: Widget) -> Widget

        /// Sets the menu shown when the target is right-clicked.
        ///
        /// - Parameters:
        ///   - contextMenuTarget: The target to update.
        ///   - content: The menu's items.
        ///   - environment: The current environment.
        func updateContextMenuTarget(
            _ contextMenuTarget: Widget,
            content: ResolvedMenu,
            environment: EnvironmentValues
        )
    }
}
