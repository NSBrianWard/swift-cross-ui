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
        ///   - content: Makes the menu's items. Called when the menu opens,
        ///     not on every update: a view with many rows each with a menu
        ///     would otherwise build every menu each time it's laid out.
        ///   - environment: The current environment.
        func updateContextMenuTarget(
            _ contextMenuTarget: Widget,
            content: @escaping @MainActor () -> ResolvedMenu,
            environment: EnvironmentValues
        )
    }
}
