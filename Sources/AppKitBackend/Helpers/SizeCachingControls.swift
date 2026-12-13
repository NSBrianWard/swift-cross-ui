import AppKit

// Buttons that remember their measured size.
//
// SwiftCrossUI asks every control for its natural size on each layout pass.
// On macOS 26 and later, `NSButton.intrinsicContentSize` runs a SwiftUI
// layout each time it's called (a few milliseconds per button), so a window
// with a few dozen buttons and menus spent most of every update measuring
// controls whose size hadn't changed. These subclasses keep the size until
// AppKit invalidates it (a new title, font, image or control size does), or
// their appearance or window changes.

final class SizeCachingButton: NSButton {
    private var cachedSize: NSSize?

    override var intrinsicContentSize: NSSize {
        if let cachedSize { return cachedSize }
        let size = super.intrinsicContentSize
        cachedSize = size
        return size
    }

    override func invalidateIntrinsicContentSize() {
        cachedSize = nil
        super.invalidateIntrinsicContentSize()
    }

    override func viewDidChangeEffectiveAppearance() {
        cachedSize = nil
        super.viewDidChangeEffectiveAppearance()
    }

    override func viewDidMoveToWindow() {
        cachedSize = nil
        super.viewDidMoveToWindow()
    }
}

final class SizeCachingPopUpButton: NSPopUpButton {
    private var cachedSize: NSSize?

    override var intrinsicContentSize: NSSize {
        if let cachedSize { return cachedSize }
        let size = super.intrinsicContentSize
        cachedSize = size
        return size
    }

    override func invalidateIntrinsicContentSize() {
        cachedSize = nil
        super.invalidateIntrinsicContentSize()
    }

    override func viewDidChangeEffectiveAppearance() {
        cachedSize = nil
        super.viewDidChangeEffectiveAppearance()
    }

    override func viewDidMoveToWindow() {
        cachedSize = nil
        super.viewDidMoveToWindow()
    }

    // The selected item's title sets the button's width.
    override func select(_ item: NSMenuItem?) {
        cachedSize = nil
        super.select(item)
    }

    override func selectItem(at index: Int) {
        cachedSize = nil
        super.selectItem(at: index)
    }
}
