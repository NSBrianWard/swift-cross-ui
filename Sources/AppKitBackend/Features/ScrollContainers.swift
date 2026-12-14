import AppKit
@_spi(Backends) import SwiftCrossUI

extension AppKitBackend: BackendFeatures.ScrollContainers {
    public var scrollBarWidth: Int {
        // We assume that all scrollers have their controlSize set to `.regular` by default.
        // The internet seems to indicate that this is true regardless of any system wide
        // preferences etc.
        if NSScroller.preferredScrollerStyle == .overlay {
            0
        } else {
            Int(
                NSScroller.scrollerWidth(
                    for: .regular,
                    scrollerStyle: NSScroller.preferredScrollerStyle
                ).rounded(.awayFromZero)
            )
        }
    }

    public func createScrollContainer(for child: Widget) -> Widget {
        // Frames, not constraints: the document view is as large as its
        // child (sized by SwiftCrossUI) and at least as large as the clip view.
        let scrollView = FrameScrollView()
        let documentView = ScrollDocumentView()
        documentView.addWrappedChild(child)
        scrollView.documentView = documentView
        scrollView.drawsBackground = false
        documentView.fit()

        return scrollView
    }

    public func updateScrollContainer(
        _ scrollView: Widget,
        environment: EnvironmentValues,
        bounceHorizontally: Bool,
        bounceVertically: Bool,
        hasHorizontalScrollBar: Bool,
        hasVerticalScrollBar: Bool
    ) {
        let scrollView = scrollView as! NSScrollView
        scrollView.hasVerticalScroller = hasVerticalScrollBar
        scrollView.hasHorizontalScroller = hasHorizontalScrollBar
        scrollView.verticalScrollElasticity = bounceVertically ? .allowed : .none
        scrollView.horizontalScrollElasticity = bounceHorizontally ? .allowed : .none
    }
}
