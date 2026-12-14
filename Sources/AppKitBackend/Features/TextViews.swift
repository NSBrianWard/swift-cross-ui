import AppKit
@_spi(Backends) import SwiftCrossUI

extension AppKitBackend: BackendFeatures.TextViews {
    public func size(
        of text: String,
        whenDisplayedIn widget: Widget,
        proposedWidth: Int?,
        proposedHeight: Int?,
        environment: EnvironmentValues
    ) -> SIMD2<Int> {
        // Text is measured again on every layout pass, almost always with
        // the same font and size; measuring is the expensive part.
        let key = TextMeasurementKey(
            text: text,
            font: environment.resolvedFont,
            proposedWidth: proposedWidth,
            proposedHeight: proposedHeight,
            lineLimit: environment.lineLimitSettings?.limit,
            reservesSpace: environment.lineLimitSettings?.reservesSpace ?? false
        )
        if let cached = TextMeasurementCache.shared.sizes[key] {
            return cached
        }
        let size = measure(
            text,
            proposedWidth: proposedWidth,
            proposedHeight: proposedHeight,
            environment: environment
        )
        TextMeasurementCache.shared.insert(size, for: key)
        return size
    }

    private func measure(
        _ text: String,
        proposedWidth: Int?,
        proposedHeight: Int?,
        environment: EnvironmentValues
    ) -> SIMD2<Int> {
        let proposedSize = NSSize(
            width: proposedWidth.map(Double.init) ?? .greatestFiniteMagnitude,
            height: proposedHeight.map(Double.init) ?? .greatestFiniteMagnitude
        )
        let rect = NSString(string: text).boundingRect(
            with: proposedSize,
            options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
            attributes: Self.attributes(forTextIn: environment)
        )

        var height = rect.size.height

        if let lineLimitSettings = environment.lineLimitSettings {
            let limitedHeight =
                Double(max(lineLimitSettings.limit, 1)) * environment.resolvedFont.lineHeight

            if limitedHeight < height || lineLimitSettings.reservesSpace {
                height = limitedHeight
            }
        }

        return SIMD2(
            Int(rect.size.width.rounded(.awayFromZero)),
            Int(height.rounded(.awayFromZero))
        )
    }

    public func createTextView() -> Widget {
        let field = NSTextField(wrappingLabelWithString: "")
        // Somewhat unintuitively, this changes the behaviour of the text field even
        // though it's not editable. It prevents the text from resetting to default
        // styles when clicked (yeah that happens...)
        field.allowsEditingTextAttributes = true
        field.isSelectable = false
        field.cell?.truncatesLastVisibleLine = true
        return field
    }

    public func updateTextView(
        _ textView: Widget,
        content: String,
        environment: EnvironmentValues
    ) {
        let field = textView as! NSTextField
        // Setting the same string again still invalidates the field's size
        // and redraws it, on every layout pass.
        let string = Self.attributedString(for: content, in: environment)
        if !field.attributedStringValue.isEqual(to: string) {
            field.attributedStringValue = string
        }
        if field.isSelectable && !environment.isTextSelectionEnabled {
            field.abortEditing()
        }
        field.isSelectable = environment.isTextSelectionEnabled
    }

    static func attributedString(
        for text: String,
        in environment: EnvironmentValues,
        useTextColor: Bool = false
    ) -> NSAttributedString {
        NSAttributedString(
            string: text,
            attributes: attributes(forTextIn: environment, useTextColor: useTextColor)
        )
    }

    private static func attributes(
        forTextIn environment: EnvironmentValues,
        useTextColor: Bool = false
    ) -> [NSAttributedString.Key: Any] {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment =
            switch environment.multilineTextAlignment {
                case .leading:
                    .left
                case .center:
                    .center
                case .trailing:
                    .right
            }

        let resolvedFont = environment.resolvedFont

        // This is definitely what these properties were intended for
        paragraphStyle.minimumLineHeight = CGFloat(resolvedFont.lineHeight)
        paragraphStyle.maximumLineHeight = CGFloat(resolvedFont.lineHeight)
        paragraphStyle.lineSpacing = 0

        let foregroundColor: NSColor
        if useTextColor,
           environment.suggestedForegroundColor
           == environment.colorScheme.defaultForegroundColor
        {
            foregroundColor = NSColor.textColor
        } else {
            foregroundColor = NSColor.overridingVibrancy(
                with: environment.suggestedForegroundColor.resolve(in: environment).nsColor
            )
        }

        return [
            .foregroundColor: foregroundColor,
            .font: font(for: resolvedFont),
            .paragraphStyle: paragraphStyle,
        ]
    }

    static func font(for font: Font.Resolved) -> NSFont {
        if let cached = TextMeasurementCache.shared.fonts[font] {
            return cached
        }
        let nsFont = makeFont(for: font)
        TextMeasurementCache.shared.fonts[font] = nsFont
        return nsFont
    }

    private static func makeFont(for font: Font.Resolved) -> NSFont {
        let size = CGFloat(font.pointSize)
        let weight = weight(for: font.weight)

        let nsFont: NSFont
        switch font.identifier.kind {
            case .system:
                switch font.design {
                    case .default:
                        nsFont = NSFont.systemFont(ofSize: size, weight: weight)
                    case .monospaced:
                        nsFont = NSFont.monospacedSystemFont(ofSize: size, weight: weight)
                }
        }

        if font.isItalic {
            return NSFontManager.shared.convert(nsFont, toHaveTrait: .italicFontMask)
        } else {
            return nsFont
        }
    }

    static func weight(for weight: Font.Weight) -> NSFont.Weight {
        switch weight {
            case .thin:
                .thin
            case .ultraLight:
                .ultraLight
            case .light:
                .light
            case .regular:
                .regular
            case .medium:
                .medium
            case .semibold:
                .semibold
            case .bold:
                .bold
            case .black:
                .black
            case .heavy:
                .heavy
        }
    }
}

extension NSColor {
    /// Makes AppKit not apply vibrancy changes to the given color.
    static func overridingVibrancy(with color: NSColor) -> NSColor {
        NSColor(name: nil) { _ in
            color
        }
    }
}

/// What a text measurement depends on.
struct TextMeasurementKey: Hashable {
    var text: String
    var font: Font.Resolved
    var proposedWidth: Int?
    var proposedHeight: Int?
    var lineLimit: Int?
    var reservesSpace: Bool
}

/// Measured text sizes and fonts, reused across layout passes.
@MainActor
final class TextMeasurementCache {
    static let shared = TextMeasurementCache()

    private(set) var sizes: [TextMeasurementKey: SIMD2<Int>] = [:]
    var fonts: [Font.Resolved: NSFont] = [:]

    func insert(_ size: SIMD2<Int>, for key: TextMeasurementKey) {
        // A window's worth of labels at a few widths; dropping everything now
        // and then keeps one-off strings from piling up.
        if sizes.count >= 20_000 {
            sizes.removeAll(keepingCapacity: true)
        }
        sizes[key] = size
    }
}
