import CGtk
import Gtk
@_spi(Backends) import SwiftCrossUI

extension GtkBackend: BackendFeatures.ContextMenus {
    public func createContextMenuTarget(wrapping child: Widget) -> Widget {
        let gesture = GestureClick()
        gtk_gesture_single_set_button(gesture.opaquePointer, guint(GDK_BUTTON_SECONDARY))
        child.addEventController(gesture)
        return child
    }

    public func updateContextMenuTarget(
        _ contextMenuTarget: Widget,
        content: @escaping @MainActor () -> ResolvedMenu,
        environment: EnvironmentValues
    ) {
        guard let gesture = contextMenuTarget.eventControllers.lazy.compactMap({ controller -> GestureClick? in
            guard let click = controller as? GestureClick,
                  gtk_gesture_single_get_button(click.opaquePointer) == GDK_BUTTON_SECONDARY else { return nil }
            return click
        }).first else { return }
        gesture.pressed = { [weak self, weak contextMenuTarget] _, nPress, x, y in
            guard let self, let contextMenuTarget, environment.isEnabled, nPress == 1 else { return }
            let menu = self.createPopoverMenu()
            self.updatePopoverMenu(menu, content: content(), environment: environment)
            self.showPopoverMenu(menu, at: SIMD2(Int(x), Int(y)), relativeTo: contextMenuTarget, closeHandler: {})
        }
    }
}
