import AppKit
@_spi(Backends) import SwiftCrossUI

@MainActor
enum MenuBar {
    // You may notice that multiple different base types are used in the
    // action selectors of the various menu items. This is because the
    // selectors get sent to the app's first responder at the time of
    // the command getting sent. If the first responder doesn't have a
    // method matching the selector, then AppKit automatically disables
    // the corresponding menu item.

    /// The app's name to use in menus.
    private static var appName: String {
        ProcessInfo.processInfo.processName
    }

    private static var appMenu: (appMenu: NSMenu, servicesMenu: NSMenu) {
        let servicesMenu = NSMenu(title: "Services")
        let servicesMenuItem = NSMenuItem(title: "Services", action: nil)
        servicesMenuItem.submenu = servicesMenu

        // The first menu item is special and always takes on the name of the app.
        let appMenu = NSMenu(
            title: appName,
            items: [
                NSMenuItem(
                    title: "About \(appName)",
                    action: #selector(NSApplication.orderFrontStandardAboutPanel(_:))
                ),
                NSMenuItem.separator(),
                servicesMenuItem,
                NSMenuItem.separator(),
                NSMenuItem(
                    title: "Hide \(appName)",
                    action: #selector(NSApplication.hide(_:)),
                    keyEquivalent: ("h", .command)
                ),
                NSMenuItem(
                    title: "Hide Others",
                    action: #selector(NSApplication.hideOtherApplications(_:)),
                    keyEquivalent: ("h", [.option, .command])
                ),
                NSMenuItem(
                    title: "Show All",
                    action: #selector(NSApplication.unhideAllApplications(_:))
                ),
                NSMenuItem.separator(),
                NSMenuItem(
                    title: "Quit \(appName)",
                    action: #selector(NSApplication.terminate(_:)),
                    keyEquivalent: ("q", .command)
                ),
            ]
        )

        return (appMenu, servicesMenu)
    }

    private static var fileMenu: NSMenu {
        NSMenu(
            title: "File",
            items: [
                NSMenuItem(
                    title: "Close",
                    action: #selector(NSWindow.performClose(_:)),
                    keyEquivalent: ("w", .command)
                )
            ]
        )
    }

    private static var editMenu: NSMenu {
        NSMenu(
            title: "Edit",
            items: [
                // NB: We've failed to find which class (if any) `undo:` and `redo: are supposed
                // to come from, and the following Apple documentation article makes it sound
                // like they're just stringly-typed ObjC messages:
                // https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/UndoArchitecture/Articles/AppKitUndo.html
                //
                // The double parentheses are needed to silence compiler warnings.
                NSMenuItem(
                    title: "Undo",
                    action: Selector(("undo:")),
                    keyEquivalent: ("z", .command)
                ),
                NSMenuItem(
                    title: "Redo",
                    action: Selector(("redo:")),
                    keyEquivalent: ("z", [.command, .shift])
                ),

                NSMenuItem.separator(),

                NSMenuItem(
                    title: "Cut",
                    action: #selector(NSText.cut(_:)),
                    keyEquivalent: ("x", .command)
                ),
                NSMenuItem(
                    title: "Copy",
                    action: #selector(NSText.copy(_:)),
                    keyEquivalent: ("c", .command)
                ),
                NSMenuItem(
                    title: "Paste",
                    action: #selector(NSText.paste(_:)),
                    keyEquivalent: ("v", .command)
                ),
                NSMenuItem(
                    title: "Paste and Match Style",
                    action: #selector(NSTextView.pasteAsPlainText(_:)),
                    keyEquivalent: ("v", [.command, .option, .shift])
                ),
                NSMenuItem(
                    title: "Delete",
                    action: #selector(NSText.delete(_:))
                ),
                NSMenuItem(
                    title: "Select All",
                    action: #selector(NSText.selectAll(_:)),
                    keyEquivalent: ("a", .command)
                ),

                NSMenuItem.separator(),

                // The standard text submenus. Text views answer them; AppKit disables
                // them elsewhere.
                submenu("Spelling and Grammar", [
                    NSMenuItem(
                        title: "Show Spelling and Grammar",
                        action: #selector(NSText.showGuessPanel(_:)),
                        keyEquivalent: (":", .command)
                    ),
                    NSMenuItem(
                        title: "Check Document Now",
                        action: #selector(NSText.checkSpelling(_:)),
                        keyEquivalent: (";", .command)
                    ),
                    NSMenuItem.separator(),
                    NSMenuItem(
                        title: "Check Spelling While Typing",
                        action: #selector(NSTextView.toggleContinuousSpellChecking(_:))
                    ),
                    NSMenuItem(
                        title: "Check Grammar With Spelling",
                        action: #selector(NSTextView.toggleGrammarChecking(_:))
                    ),
                    NSMenuItem(
                        title: "Correct Spelling Automatically",
                        action: #selector(NSTextView.toggleAutomaticSpellingCorrection(_:))
                    ),
                ]),
                submenu("Substitutions", [
                    NSMenuItem(
                        title: "Show Substitutions",
                        action: #selector(NSTextView.orderFrontSubstitutionsPanel(_:))
                    ),
                    NSMenuItem.separator(),
                    NSMenuItem(
                        title: "Smart Copy/Paste",
                        action: #selector(NSTextView.toggleSmartInsertDelete(_:))
                    ),
                    NSMenuItem(
                        title: "Smart Quotes",
                        action: #selector(NSTextView.toggleAutomaticQuoteSubstitution(_:))
                    ),
                    NSMenuItem(
                        title: "Smart Dashes",
                        action: #selector(NSTextView.toggleAutomaticDashSubstitution(_:))
                    ),
                    NSMenuItem(
                        title: "Smart Links",
                        action: #selector(NSTextView.toggleAutomaticLinkDetection(_:))
                    ),
                    NSMenuItem(
                        title: "Data Detectors",
                        action: #selector(NSTextView.toggleAutomaticDataDetection(_:))
                    ),
                    NSMenuItem(
                        title: "Text Replacement",
                        action: #selector(NSTextView.toggleAutomaticTextReplacement(_:))
                    ),
                ]),
                submenu("Transformations", [
                    NSMenuItem(
                        title: "Make Upper Case",
                        action: #selector(NSResponder.uppercaseWord(_:))
                    ),
                    NSMenuItem(
                        title: "Make Lower Case",
                        action: #selector(NSResponder.lowercaseWord(_:))
                    ),
                    NSMenuItem(
                        title: "Capitalize",
                        action: #selector(NSResponder.capitalizeWord(_:))
                    ),
                ]),
                submenu("Speech", [
                    NSMenuItem(
                        title: "Start Speaking",
                        action: #selector(NSTextView.startSpeaking(_:))
                    ),
                    NSMenuItem(
                        title: "Stop Speaking",
                        action: #selector(NSTextView.stopSpeaking(_:))
                    ),
                ]),
            ]
        )
    }

    private static func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil)
        item.submenu = NSMenu(title: title, items: items)
        return item
    }

    private static var viewMenu: NSMenu {
        // AppKit adds the default menu items for us.
        NSMenu(title: "View")
    }

    private static var windowMenu: NSMenu {
        NSMenu(
            title: "Window",
            items: [
                // AppKit automatically adds the Command+M shortcut to Minimize. (This is the
                // only menu item I know of where this happens.)
                NSMenuItem(
                    title: "Minimize",
                    action: #selector(NSWindow.performMiniaturize(_:))
                ),
                NSMenuItem(
                    title: "Zoom",
                    action: #selector(NSWindow.performZoom(_:))
                ),

                NSMenuItem.separator(),
                NSMenuItem(
                    title: "Bring All to Front",
                    action: #selector(NSApplication.arrangeInFront(_:))
                ),
            ]
        )
    }

    private static var helpMenu: NSMenu {
        NSMenu(
            title: "Help",
            items: [
                NSMenuItem(
                    title: "\(appName) Help",
                    action: #selector(NSApplication.showHelp(_:))
                )
            ]
        )
    }

    static func setUpMenuBar(extraMenus: [NSMenuItem]) {
        let (appMenu, servicesMenu) = MenuBar.appMenu
        let fileMenu = MenuBar.fileMenu
        let editMenu = MenuBar.editMenu
        let viewMenu = MenuBar.viewMenu
        let windowMenu = MenuBar.windowMenu
        let helpMenu = MenuBar.helpMenu

        var uniqueMenus: [NSMenuItem] = []
        do {
            let defaultMenus = [appMenu, fileMenu, editMenu, viewMenu, windowMenu, helpMenu]
            for menu in extraMenus {
                // To merge app-defined File, Edit, View, Window, and Help menus (and a menu
                // titled with the app's name, for the app menu) with our own, we check if the
                // menu titles match. If they do, we move every item from the user's menu to
                // our own.
                if let submenu = menu.submenu,
                   let matchingMenu = defaultMenus.first(where: { $0.title == menu.title })
                {
                    let items = submenu.items
                    submenu.removeAllItems()
                    merge(items, into: matchingMenu)
                } else {
                    uniqueMenus.append(menu)
                }
            }
        }

        let menuBar = NSMenu()
        // A Format menu goes between Edit and View, as the HIG orders them.
        let formatMenus = uniqueMenus.filter { $0.title == "Format" }
        uniqueMenus.removeAll { $0.title == "Format" }
        for menu in [appMenu, fileMenu, editMenu] {
            let menuItem = NSMenuItem()
            menuItem.submenu = menu
            menuBar.addItem(menuItem)
        }
        menuBar.items += formatMenus
        let viewMenuItem = NSMenuItem()
        viewMenuItem.submenu = viewMenu
        menuBar.addItem(viewMenuItem)
        menuBar.items += uniqueMenus
        for menu in [windowMenu, helpMenu] {
            let menuItem = NSMenuItem()
            menuItem.submenu = menu
            menuBar.addItem(menuItem)
        }

        NSApplication.shared.servicesMenu = servicesMenu
        NSApplication.shared.windowsMenu = windowMenu
        NSApplication.shared.helpMenu = helpMenu
        NSApplication.shared.mainMenu = menuBar
    }
}

extension MenuBar {
    /// Adds an app's items to one of the default menus.
    ///
    /// An item titled like a default item (say, "Undo" or "About MyApp")
    /// takes that item's place, so the app can supply its own action without
    /// the menu showing the command twice; the default's key equivalent is
    /// kept unless the app's item has its own. Other items go where they sit
    /// relative to those: before the first item that took a default's place,
    /// or after the last one. With none, they're added at the end. A
    /// separator next to an existing one is dropped.
    static func merge(_ items: [NSMenuItem], into menu: NSMenu) {
        func match(_ item: NSMenuItem) -> Int? {
            guard !item.isSeparatorItem else { return nil }
            return menu.items.firstIndex { !$0.isSeparatorItem && $0.title == item.title }
        }
        func isSeparator(at index: Int) -> Bool {
            menu.items.indices.contains(index) && menu.items[index].isSeparatorItem
        }

        var cursor = items.lazy.compactMap(match).first ?? menu.items.count
        var inserted = false
        for item in items {
            if let index = match(item) {
                let replaced = menu.items[index]
                if item.keyEquivalent.isEmpty, !replaced.keyEquivalent.isEmpty {
                    item.keyEquivalent = replaced.keyEquivalent
                    item.keyEquivalentModifierMask = replaced.keyEquivalentModifierMask
                }
                menu.removeItem(at: index)
                menu.insertItem(item, at: index)
                cursor = index + 1
            } else if item.isSeparatorItem {
                if isSeparator(at: cursor) {
                    cursor += 1
                } else if cursor > 0, !isSeparator(at: cursor - 1) {
                    menu.insertItem(item, at: cursor)
                    cursor += 1
                }
            } else {
                menu.insertItem(item, at: cursor)
                cursor += 1
                inserted = true
            }
        }
        // Keep the app's last group apart from the default items after it.
        if inserted, cursor < menu.items.count, !isSeparator(at: cursor), !isSeparator(at: cursor - 1) {
            menu.insertItem(NSMenuItem.separator(), at: cursor)
        }
    }
}

extension NSMenuItem {
    convenience init(
        title: String,
        action selector: Selector?,
        keyEquivalent: (key: String, modifiers: NSEvent.ModifierFlags)? = nil
    ) {
        self.init(title: title, action: selector, keyEquivalent: keyEquivalent?.key ?? "")
        if let modifiers = keyEquivalent?.modifiers {
            self.keyEquivalentModifierMask = modifiers
        }
    }
}

extension NSMenu {
    convenience init(title: String, items: [NSMenuItem]) {
        self.init(title: title)
        self.items = items
    }
}
