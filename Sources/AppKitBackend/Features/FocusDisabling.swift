import AppKit
@_spi(Backends) import SwiftCrossUI

extension AppKitBackend: BackendFeatures.FocusDisabling {
    public func createFocusContainer() -> NSView {
        FocusabilityContainer()
    }

    public func updateFocusContainer(
        _ widget: NSView,
        focusability: Focusability
    ) {
        let container = widget as! FocusabilityContainer
        container.focusability = focusability
    }
}
