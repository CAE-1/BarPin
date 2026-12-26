# BarPin

[简体中文](../README.md) · macOS 13+ · Swift / SwiftUI · [MIT](../LICENSE)

Keep the menu bar visible while coding and let it disappear during movies. BarPin sets full-screen menu bar preferences per app and leaves the system default alone.

<img src="en.png" width="640" alt="Sample rules showing the menu bar in two editors, hiding it in a player and using the system default in a browser.">

*The preview uses fictional apps. Your list starts empty.*

## Quick start

1. Drag one or more app bundles into the window, choose **Add apps** (⌘O) or pick a running app. Adding an app preserves its existing preference.
2. Choose **Show**, **Auto-hide** or **System**. System deletes the per-app override.
3. Save your work, quit the changed app with ⌘Q and reopen it in native full screen.

Click the rectangle in the menu bar to reopen BarPin or right-click it to quit. Rules persist when BarPin quits. Search by name or bundle ID and use ⌘R to refresh.

## Build

Use Swift 5.9 or later and a macOS SDK from Xcode or Apple's Command Line Tools. From the repository root, run these commands.

```sh
swift run RuleChecks
./Scripts/build.sh
open dist/BarPin.app
```

Move the built app to Applications. Local builds target the current architecture. Prebuilt archives target Apple silicon and carry an ad hoc signature without Developer ID or Apple notarization. If macOS blocks a download, review the source and build locally.

## Scope and privacy

BarPin sets or removes the Boolean preference `AppleMenuBarVisibleInFullscreen` in the selected app's domain. Readback verifies the preference. This undocumented setting may be ignored by macOS, sandboxed apps, managed devices and apps with custom full-screen modes. All windows and tabs sharing a bundle ID share the same rule.

The running-app picker reads local app information. BarPin stores selected bundle IDs and change timestamps locally. It makes no network requests, collects no analytics, requires no Accessibility permission and never quits other apps.

Removing an app from the list leaves the preference in place. Add it again to manage it. Before uninstalling BarPin, select System to clear overrides or restore earlier choices manually, then quit and remove BarPin.

## Development

The preference implementation is in `Sources/BarPinCore`. The menu bar app and views live in `Sources/BarPin`. RuleChecks uses a temporary preference domain to test round trips, idempotence, isolation and unexpected types. Redact personal paths, account details and app lists from bug reports.
