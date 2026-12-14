@_spi(Backends) import SwiftCrossUI
import WinUI

extension WinUIBackend: BackendFeatures.ViewVisibility {
    public func setVisibility(of widget: Widget, visible: Bool) {
        let visibility: WinUI.Visibility = visible ? .visible : .collapsed
        if widget.visibility != visibility {
            widget.visibility = visibility
        }
    }
}
