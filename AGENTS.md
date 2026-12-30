# paralax-swift-ui: notes for AI agents

Shared SwiftUI package, module `ParalaXSwiftUI`. API overview: `docs/ai-reference/api.md`.

## Layout

- `Package.swift`: library `ParalaXSwiftUI`, test target `ParalaXSwiftUITests` (Swift Testing).
- `Sources/ParalaXSwiftUI/`: `ModalShell.swift` (shell, button style, key hint), `ModalSizing.swift` (`ModalLayout`,
  `.modalSizing`, `\.modalWidth`), `ParalaXAction.swift`, `CommandCluster.swift`, `ActionToolbar.swift` (native `.toolbar`
  content), `FittingRows.swift`, `ParalaXTheme.swift` (tokens, `.paralaxGlass`), `InDock.swift` (macOS only), `StatusBar.swift`.
- `Tests/ParalaXSwiftUITests/`: only non-trivial logic (modal math, row fitting, action state and overflow, toolbar titles and groups).

## Build and test

```sh
swift build
swift test
xcodebuild -scheme paralax-swift-ui -destination 'generic/platform=iOS' build
```

Run one build at a time when several builds share the machine.

## Rules

- No dependencies. Minimum macOS 15 / iOS 18; newer APIs behind `if #available`.
- Swift 6 language mode, strict concurrency clean.
- Ponytail mode: shortest working code, `ponytail:` comments on deliberate shortcuts. English, no emoji.
- Every public symbol has a short doc comment.
- Docs (`README.md`, `docs/ai-reference/api.md`) change in the same commit as the code.
- Semver git tags; a breaking API change is a major version.
