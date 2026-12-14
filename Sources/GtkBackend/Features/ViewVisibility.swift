import Gtk
@_spi(Backends) import SwiftCrossUI

extension GtkBackend: BackendFeatures.ViewVisibility {
    public func setVisibility(of widget: Widget, visible: Bool) {
        if visible {
            widget.show()
        } else {
            widget.hide()
        }
    }
}
