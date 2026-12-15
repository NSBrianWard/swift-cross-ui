/// Measured text sizes, reused across layout passes.
///
/// Every layout pass measures every label again, almost always with the same
/// text, font and proposed size. Measuring is the expensive part (a XAML
/// layout on WinUI, Pango on GTK, a text system query on UIKit), so backends
/// keep the answers here.
@_spi(Backends)
@MainActor
public final class TextMeasurementCache {
    /// What a measurement depends on. `variant` is for anything else a
    /// backend's measurement depends on (such as a label's ellipsis mode).
    public struct Key: Hashable, Sendable {
        public var text: String
        public var font: Font.Resolved
        public var proposedWidth: Int?
        public var proposedHeight: Int?
        public var lineLimit: Int?
        public var reservesSpace: Bool
        public var variant: String

        @MainActor
        public init(
            text: String,
            environment: EnvironmentValues,
            proposedWidth: Int?,
            proposedHeight: Int?,
            variant: String = ""
        ) {
            self.text = text
            font = environment.resolvedFont
            self.proposedWidth = proposedWidth
            self.proposedHeight = proposedHeight
            lineLimit = environment.lineLimitSettings?.limit
            reservesSpace = environment.lineLimitSettings?.reservesSpace ?? false
            self.variant = variant
        }
    }

    public static let shared = TextMeasurementCache()

    private var sizes: [Key: SIMD2<Int>] = [:]

    /// The size for `key`, measured with `measure` the first time.
    public func size(for key: Key, measure: () -> SIMD2<Int>) -> SIMD2<Int> {
        if let cached = sizes[key] { return cached }
        let size = measure()
        // A window's worth of labels at a few widths; dropping everything now
        // and then keeps one-off strings from piling up.
        if sizes.count >= 20_000 { sizes.removeAll(keepingCapacity: true) }
        sizes[key] = size
        return size
    }
}
