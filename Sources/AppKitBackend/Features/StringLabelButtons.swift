import AppKit
@_spi(Backends) import SwiftCrossUI

extension AppKitBackend: BackendFeatures.StringLabelButtons {
    public func createSimpleButton() -> Widget {
        SizeCachingButton()
    }

    public func updateSimpleButton(
        _ button: Widget,
        label: String,
        environment: EnvironmentValues,
        action: @escaping () -> Void
    ) {
        let button = button as! NSButton
        // Only on change: each assignment discards the button's cached
        // size, and measuring it again is expensive (see `setIfChanged`).
        button.setIfChanged(\.attributedTitle, to: Self.attributedString(
            for: label,
            in: environment.with(\.multilineTextAlignment, .center)
        ))
        button.setIfChanged(\.appearance, to: environment.colorScheme.nsAppearance)
        button.setIfChanged(\.isEnabled, to: environment.isEnabled)

        button.onAction = { _ in
            action()
        }
    }
}
