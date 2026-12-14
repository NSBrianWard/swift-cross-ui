extension BackendFeatures {
    /// Hiding a view without removing it (see ``KeepAlive``). Optional:
    /// without it, ``KeepAlive`` takes hidden views out of their container
    /// instead (they're still kept, just not shown).
    @MainActor
    public protocol ViewVisibility: BackendFeatures.Core {
        /// Shows or hides a widget. A hidden widget isn't drawn and doesn't
        /// receive input, but keeps its place in its container.
        func setVisibility(of widget: Widget, visible: Bool)
    }
}
