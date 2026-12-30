# paralax-swift-ui

Shared SwiftUI package of the ParalaX apps, used by [Swiftium](https://github.com/ParalaXEngineering/swiftium). Module
`ParalaXSwiftUI`: modal shell and sizing, command cluster, status bar, colour tokens and glass. macOS 15 / iOS 18, Swift 6,
no dependencies. Maintained by ParalaX Engineering.

## Add it

Xcode: File > Add Package Dependencies, `https://github.com/ParalaXEngineering/ParalaXSwiftUI`, rule "Up to Next Major
Version" from `1.2.0`. In `Package.swift`:

```swift
.package(url: "https://github.com/ParalaXEngineering/ParalaXSwiftUI", from: "1.2.0")
```

Local override while editing the package: drag the local `paralax-swift-ui` folder into the app's Xcode project (Project
navigator). Xcode then builds the local copy instead of the pinned version; remove the reference to go back.

## Use it

```swift
import ParalaXSwiftUI

// A content modal: 85 % x 88 % of the window, clamped by the preset.
.sheet(isPresented: $editing) {
    ModalShell(systemImage: "slider.horizontal.3", subtitle: "3 fields") {
        Text("Properties")
    } content: {
        Form { /* ... */ }
    } footer: {
        ModalKeyHint("Esc", "Cancel")
        Spacer()
        Button("Cancel") { editing = false }.buttonStyle(ModalButtonStyle()).keyboardShortcut(.cancelAction)
        Button("Save") { save() }.buttonStyle(ModalButtonStyle(prominent: true)).keyboardShortcut(.defaultAction)
    }
    .modalSizing(.form)
}

// Inside the modal: switch to a stacked layout on a narrow grant.
@Environment(\.modalWidth) private var width

// Two rows of actions; overflow ends in More.
CommandCluster([
    ParalaXAction(id: "rotate", title: "Rotate", systemImage: "rotate.right") { rotate() },
    ParalaXAction(id: "lock", title: "Lock", systemImage: "lock", isOn: locked) { locked.toggle() },
    ParalaXAction(id: "solve", title: "Solve", systemImage: "wand.and.stars", isEnabled: false, disabledReason: "No rules"),
], columns: CommandCluster.columns(fitting: 300))

// 1.5.0: a native toolbar from groups of actions: icon only by default, the bottom bar on iPhone.
.toolbar {
    ActionToolbar([
        [ParalaXAction(id: "add", title: "Add", systemImage: "plus", showsTitle: true) { add() }],
        [ParalaXAction(id: "lock", title: "Lock", systemImage: "lock", isOn: locked) { locked.toggle() }],
        // 1.6.0: a choice of values, as segments (.titles, .icons) or a menu that shows the present value (.menu)
        [ParalaXAction(id: "unit", title: "Units", subItems: units.map { u in
            ParalaXAction(id: u.name, title: u.name, isOn: u == unit) { unit = u }
        }, choice: .titles, helpText: "Units (Q)", accessibilityID: "units")],
    ], compact: horizontalSizeClass == .compact)
}

// 1.1.0: non-modal accent capsule button; tokens `accentFill` (fill behind white text) and `danger`.
Button("Send") { send() }.buttonStyle(CapsuleButtonStyle())

// 1.2.0: bottom status strip with an optional progress slot.
StatusBar(progress: "Loading…")

// Tokens, glass, Dock.
Text("Note").foregroundStyle(ParalaXTheme.label)
chip.paralaxGlass(in: Capsule())
WindowGroup { Settings().inDock() }   // macOS: menu bar app shows in the Dock while the window is open
```

## Versioning

This package uses semver git tags (`1.0.0`, `1.1.0`, ...).

## Build and test

```sh
swift build
swift test
xcodebuild -scheme paralax-swift-ui -destination 'generic/platform=iOS' build
```

## Licence and contributing

Mozilla Public License 2.0, see [LICENSE](LICENSE). Contributions need a DCO sign-off: see [CONTRIBUTING.md](CONTRIBUTING.md).
