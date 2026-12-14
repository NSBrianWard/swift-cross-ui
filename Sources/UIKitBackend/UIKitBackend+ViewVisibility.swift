@_spi(Backends) import SwiftCrossUI
import UIKit

extension UIKitBackend: BackendFeatures.ViewVisibility {
    public func setVisibility(of widget: any WidgetProtocol, visible: Bool) {
        if widget.view.isHidden == visible {
            widget.view.isHidden = !visible
        }
    }
}
