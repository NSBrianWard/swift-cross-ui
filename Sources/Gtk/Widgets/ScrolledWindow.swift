import CGtk

public class ScrolledWindow: Widget {
    var child: Widget?

    public convenience init() {
        self.init(gtk_scrolled_window_new())
    }

    open override func didMoveToParent() {
        super.didMoveToParent()
    }

    @GObjectProperty(named: "min-content-width") public var minimumContentWidth: Int
    @GObjectProperty(named: "max-content-width") public var maximumContentWidth: Int

    @GObjectProperty(named: "min-content-height") public var minimumContentHeight: Int
    @GObjectProperty(named: "max-content-height") public var maximumContentHeight: Int

    @GObjectProperty(named: "propagate-natural-height") public var propagateNaturalHeight: Bool
    @GObjectProperty(named: "propagate-natural-width") public var propagateNaturalWidth: Bool

    public func setScrollBarPresence(hasVerticalScrollBar: Bool, hasHorizontalScrollBar: Bool) {
        gtk_scrolled_window_set_policy(
            opaquePointer,
            hasHorizontalScrollBar ? GTK_POLICY_AUTOMATIC : GTK_POLICY_NEVER,
            hasVerticalScrollBar ? GTK_POLICY_AUTOMATIC : GTK_POLICY_NEVER
        )
        pinsHorizontalOffset = !hasHorizontalScrollBar
        pinsVerticalOffset = !hasVerticalScrollBar
        watchOffsets()
        if pinsHorizontalOffset { horizontalAdjustment?.resetToStart() }
        if pinsVerticalOffset { verticalAdjustment?.resetToStart() }
    }

    // GTK_POLICY_NEVER only hides a scroll bar. When a child's minimum size
    // is a little wider than the size SwiftCrossUI gave it, the viewport can
    // still be scrolled along that axis, and moving focus into a field does
    // so: the content slides sideways and its leading edge is cut off. An
    // axis without a scroll bar is kept at its start.
    private var pinsHorizontalOffset = false
    private var pinsVerticalOffset = false
    private var horizontalAdjustment: Adjustment?
    private var verticalAdjustment: Adjustment?

    private func watchOffsets() {
        guard horizontalAdjustment == nil else { return }
        let horizontal = Adjustment(gtk_scrolled_window_get_hadjustment(opaquePointer))
        let vertical = Adjustment(gtk_scrolled_window_get_vadjustment(opaquePointer))
        horizontal.addSignal(name: "value-changed") { [weak self, weak horizontal] in
            if self?.pinsHorizontalOffset == true { horizontal?.resetToStart() }
        }
        vertical.addSignal(name: "value-changed") { [weak self, weak vertical] in
            if self?.pinsVerticalOffset == true { vertical?.resetToStart() }
        }
        horizontalAdjustment = horizontal
        verticalAdjustment = vertical
    }

    /// How much width a vertical scroll bar takes from the content beside
    /// it: none where GTK overlays its scroll bars on the content (the
    /// default), and the bar's own width where the desktop asks for
    /// permanent scroll bars (GNOME's "Always Show Scroll Bars", or
    /// `gtk-overlay-scrolling=false` in GTK's settings.ini). Read once.
    public static var reservedScrollBarWidth: Int {
        if let width = cachedReservedWidth { return width }
        let width = overlaysScrollBars() ? 0 : measuredScrollBarWidth()
        cachedReservedWidth = width
        return width
    }

    nonisolated(unsafe) private static var cachedReservedWidth: Int?

    private static func overlaysScrollBars() -> Bool {
        guard let settings = gtk_settings_get_default() else { return true }
        var storage = GValue()
        let value = g_value_init(&storage, Bool.type)!
        defer { g_value_unset(value) }
        g_object_get_property(
            UnsafeMutableRawPointer(settings).assumingMemoryBound(to: CGtk.GObject.self),
            "gtk-overlay-scrolling",
            value
        )
        return Bool(value)
    }

    /// A scrolled window with an empty child and a permanent vertical bar is
    /// exactly as wide as the bar, margins and all.
    private static func measuredScrollBarWidth() -> Int {
        let window = gtk_scrolled_window_new()!
        _ = g_object_ref_sink(window)
        defer { g_object_unref(window) }
        gtk_scrolled_window_set_policy(OpaquePointer(window), GTK_POLICY_NEVER, GTK_POLICY_ALWAYS)
        var minimum: Int32 = 0
        gtk_widget_measure(window, GTK_ORIENTATION_HORIZONTAL, -1, &minimum, nil, nil, nil)
        return Int(max(minimum, 0))
    }

    public func setChild(_ child: Widget) {
        self.child?.parentWidget = nil
        self.child = child
        gtk_scrolled_window_set_child(opaquePointer, child.widgetPointer)
        child.parentWidget = self
    }

    public func removeChild() {
        gtk_scrolled_window_set_child(opaquePointer, nil)
        child?.parentWidget = nil
        child = nil
    }

    public func getChild() -> Widget? {
        return child
    }
}

/// A scrolled window's offset along one axis.
final class Adjustment: GObject {
    func resetToStart() {
        let adjustment: UnsafeMutablePointer<GtkAdjustment> = gobjectPointer.cast()
        let lower = gtk_adjustment_get_lower(adjustment)
        if gtk_adjustment_get_value(adjustment) != lower {
            gtk_adjustment_set_value(adjustment, lower)
        }
    }
}
