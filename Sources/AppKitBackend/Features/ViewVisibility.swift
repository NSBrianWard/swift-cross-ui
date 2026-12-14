import AppKit
@_spi(Backends) import SwiftCrossUI

extension AppKitBackend: BackendFeatures.ViewVisibility {
    public func setVisibility(of widget: Widget, visible: Bool) {
        if widget.isHidden == visible {
            widget.isHidden = !visible
        }
    }
}
