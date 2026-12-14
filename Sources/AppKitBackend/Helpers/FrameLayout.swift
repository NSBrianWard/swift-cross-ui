import AppKit

/// A container whose children SwiftCrossUI places with frames rather than
/// Auto Layout constraints. SwiftCrossUI computes every size and position
/// itself, so constraints only added work: four per view, solved again by
/// the constraint engine on every change and torn down one by one when a
/// view was removed. Flipped, so positions (from the top left) are frame
/// origins as they are.
class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

/// A scroll view's document view: as large as its one child, and at least
/// as large as the visible area.
final class ScrollDocumentView: NSView {
    override var isFlipped: Bool { true }

    func fit() {
        guard let clip = superview as? NSClipView, let child = subviews.first else { return }
        let size = NSSize(
            width: max(child.frame.width, clip.bounds.width),
            height: max(child.frame.height, clip.bounds.height)
        )
        if frame.size != size {
            setFrameSize(size)
        }
    }
}

/// A scroll view that keeps its document view fitted as it's resized.
final class FrameScrollView: NSScrollView {
    override func tile() {
        super.tile()
        (documentView as? ScrollDocumentView)?.fit()
    }
}

extension NSView {
    /// Whether SwiftCrossUI should place this view with its frame when it's
    /// put in one of its containers. Native controls (buttons, pop-up
    /// buttons, switches, image views) keep constraints: they build their
    /// parts and report their bezel insets as Auto Layout lays them out,
    /// and drawn from a frame alone they fall back to an older look. Text
    /// and SwiftCrossUI's own containers, most of the views, use frames.
    var prefersFrameLayout: Bool {
        true
    }

    /// Whether SwiftCrossUI places this view with its frame (rather than
    /// with constraints, as a few wrapped native views still are).
    var usesFrameLayout: Bool {
        // A split view sizes its panes from their constraints (the detail
        // pane's width decides the sidebar's), and turns
        // translatesAutoresizingMaskIntoConstraints back on as it arranges
        // them, so its panes keep constraints regardless.
        translatesAutoresizingMaskIntoConstraints && !(superview is NSSplitView)
    }

    /// Puts a wrapper's one child at the wrapper's top left (the wrapper is
    /// given the child's size), with a frame or, for native controls, with
    /// constraints.
    func addWrappedChild(_ child: NSView) {
        addSubview(child)
        if child.prefersFrameLayout {
            child.translatesAutoresizingMaskIntoConstraints = true
            child.layoutRect.origin = .zero
        } else {
            child.translatesAutoresizingMaskIntoConstraints = false
            child.leadingAnchor.constraint(equalTo: leadingAnchor).isActive = true
            child.topAnchor.constraint(equalTo: topAnchor).isActive = true
        }
    }

    /// The rectangle SwiftCrossUI lays out: the alignment rect, which is
    /// what constraints placed. A text field's frame is 2 points larger on
    /// each side, and a button's makes room for its bezel.
    var layoutRect: NSRect {
        get { alignmentRect(forFrame: frame) }
        set {
            let newFrame = frame(forAlignmentRect: newValue)
            if frame != newFrame {
                frame = newFrame
                // Controls build their parts (a button's bezel, an image
                // view's image) when they're laid out. Constraints asked for
                // that; a frame alone doesn't, so ask for it.
                needsLayout = true
            }
            (superview as? ScrollDocumentView)?.fit()
        }
    }
}
