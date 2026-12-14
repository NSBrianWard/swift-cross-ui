import AppKit
@_spi(Backends) import SwiftCrossUI

extension AppKitBackend: BackendFeatures.HoverGestures {
    public func createHoverTarget(wrapping child: Widget) -> Widget {
        let container = NSView()

        container.addWrappedChild(child)

        let hoverGestureTarget = NSCustomHoverTarget()
        hoverGestureTarget.frame = container.bounds
        hoverGestureTarget.autoresizingMask = [.width, .height]
        container.addSubview(hoverGestureTarget)

        return container
    }

    public func updateHoverTarget(
        _ container: Widget,
        environment: EnvironmentValues,
        action: @escaping (Bool) -> Void
    ) {
        let hoverGestureTarget = container.subviews[1] as! NSCustomHoverTarget
        hoverGestureTarget.hoverChangesHandler = action
    }
}
