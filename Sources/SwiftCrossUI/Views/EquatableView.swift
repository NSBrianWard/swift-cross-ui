import Foundation

/// A view that's laid out again only when it changes: when its parent
/// updates and passes an equal view, under the same proposal and the same
/// common environment values, the last layout is kept and nothing below it
/// is laid out or committed.
///
/// SwiftCrossUI otherwise lays out every descendant of a view whose body
/// runs again, whether or not anything it shows changed. Use this around
/// views that repeat (rows of a list) and depend only on their own
/// properties. A view inside still updates itself when state or a model
/// property it reads changes.
///
/// Only some environment values are compared (``EnvironmentFingerprint``):
/// color scheme, enabled state, font, foreground color, text alignment,
/// line limit, layout spacing and the window's scale. A change to any other
/// environment value doesn't reach the view until it changes itself.
public struct EquatableView<Content: View & Equatable>: View {
    public var content: Content

    public init(content: Content) {
        self.content = content
    }

    public var body: some View {
        content
    }
}

extension View where Self: Equatable {
    /// Skips laying this view out again while it's unchanged
    /// (see ``EquatableView``).
    public func equatable() -> EquatableView<Self> {
        EquatableView(content: self)
    }
}

/// Views whose node can keep its last layout when given an equal view.
protocol SkipsEqualUpdates {
    func isEqual(to other: Any) -> Bool
}

extension EquatableView: SkipsEqualUpdates {
    func isEqual(to other: Any) -> Bool {
        guard let other = other as? Self else { return false }
        return content == other.content
    }
}

/// The environment values an ``EquatableView`` compares.
struct EnvironmentFingerprint: Equatable {
    var colorScheme: ColorScheme
    var isEnabled: Bool
    var font: Font
    var foregroundColor: Color?
    var multilineTextAlignment: HorizontalAlignment
    var lineLimitSettings: LineLimit?
    var layoutSpacing: Int
    var windowScaleFactor: Double

    init(_ environment: EnvironmentValues) {
        colorScheme = environment.colorScheme
        isEnabled = environment.isEnabled
        font = environment.font
        foregroundColor = environment.foregroundColor
        multilineTextAlignment = environment.multilineTextAlignment
        lineLimitSettings = environment.lineLimitSettings
        layoutSpacing = environment.layoutSpacing
        windowScaleFactor = environment.windowScaleFactor
    }
}

enum EquatableViewSettings {
    /// `SCUI_NO_EQUATABLE_SKIP=1` lays equatable views out every time, for
    /// comparison.
    static let isEnabled = ProcessInfo.processInfo.environment["SCUI_NO_EQUATABLE_SKIP"] == nil
}
