import AppKit
@_spi(Backends) import SwiftCrossUI

extension AppKitBackend: BackendFeatures.Pickers {
    public var supportedPickerStyles: [BackendPickerStyle] {
        [.menu, .segmented, .radioGroup]
    }

    public func createPicker(style: BackendPickerStyle) -> Widget {
        switch style {
            case .menu:
                return SizeCachingPopUpButton()
            case .segmented:
                return NSSegmentedControl()
            case .radioGroup:
                return RadioGroup()
            default:
                let message = "unsupported picker style \(style)"
                logger.critical("\(message)")
                fatalError(message)
        }
    }

    public func updatePicker(
        _ picker: Widget,
        options: [String],
        environment: EnvironmentValues,
        onChange: @escaping (Int?) -> Void
    ) {
        picker.setIfChanged(\.appearance, to: environment.colorScheme.nsAppearance)
        if let picker = picker as? NSPopUpButton {
            picker.setIfChanged(\.isEnabled, to: environment.isEnabled)

            let menu = picker.menu!
            let itemCount = menu.numberOfItems
            var titlesChanged = false

            for (item, option) in zip(menu.items, options) {
                let title = Self.attributedString(
                    for: option,
                    in: environment,
                    useTextColor: true
                )
                if item.attributedTitle != title {
                    item.attributedTitle = title
                    titlesChanged = true
                }
            }

            if menu.numberOfItems < options.count {
                for i in menu.numberOfItems..<options.count {
                    let item = NSMenuItem()
                    item.attributedTitle = Self.attributedString(
                        for: options[i],
                        in: environment,
                        useTextColor: true
                    )
                    menu.addItem(item)
                }
            } else {
                for i in (options.count..<menu.numberOfItems).reversed() {
                    menu.removeItem(at: i)
                }
            }

            // The items set the button's width.
            if titlesChanged || menu.numberOfItems != itemCount {
                picker.invalidateIntrinsicContentSize()
            }

            picker.onAction = { picker in
                let picker = picker as! NSPopUpButton
                onChange(picker.indexOfSelectedItem)
            }
            picker.setIfChanged(\.bezelStyle, to: .regularSquare)
        } else if let picker = picker as? NSSegmentedControl {
            picker.setIfChanged(\.isEnabled, to: environment.isEnabled)
            picker.setIfChanged(\.segmentCount, to: options.count)
            for (i, option) in options.enumerated() where picker.label(forSegment: i) != option {
                picker.setLabel(option, forSegment: i)
            }
            picker.onAction = { picker in
                let picker = picker as! NSSegmentedControl
                let selectedIndex = picker.selectedSegment
                onChange(selectedIndex == -1 ? nil : selectedIndex)
            }
        } else if let picker = picker as? RadioGroup {
            picker.update(options: options, environment: environment)
            picker.onChange = onChange
        }
    }

    public func setSelectedOption(ofPicker picker: Widget, to selectedOption: Int?) {
        if let picker = picker as? NSPopUpButton {
            if let index = selectedOption {
                picker.selectItem(at: index)
            } else {
                picker.select(nil)
            }
        } else if let picker = picker as? NSSegmentedControl {
            picker.selectedSegment = selectedOption ?? -1
        } else if let picker = picker as? RadioGroup {
            picker.setSelectedIndex(to: selectedOption)
        }
    }
}
