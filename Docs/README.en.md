# BarPin

[简体中文](../README.md) · macOS 13+ · Swift / SwiftUI · [MIT](../LICENSE)

Keep the menu bar visible while coding and let it disappear during movies. BarPin sets full-screen menu bar preferences per app and leaves the system default alone.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="en-dark.png">
  <img src="en.png" width="432" alt="Sample rules showing the menu bar in two editors, hiding it in a player and using the system default in a browser.">
</picture>

*The static preview uses fictional apps. Glass reflections vary in the live panel. Your list starts empty.*

## Quick start

1. Launch BarPin, then click the pin in the menu bar to open the panel below it.
2. Choose **Add apps** (⌘O), pick a running app or drop app bundles into the panel. Adding an app preserves its existing preference.
3. Choose **Show**, **Auto-hide** or **System**. System deletes the per-app override.
4. Save your work, quit the changed app with ⌘Q and reopen it in native full screen.

<img src="Brand.png" width="452" alt="BarPin and the pin symbol on light and dark menu bars">

The panel fades in and out at its final size. Click outside, click the pin again or press Esc to dismiss it. Click the pin during dismissal to reverse the fade. With Reduce Motion enabled in macOS, the panel opens and closes immediately.

Right-click the pin to quit. Rules persist when BarPin quits.

The panel shows up to six apps at once. Scroll to see more, search by name or bundle ID and use ⌘R to refresh. Closing the panel clears the search.

Press ⌘F to focus search. The monochrome design follows system appearance. Builds using the macOS 26 SDK or later use native Liquid Glass for search and tools on macOS 26 and later. Earlier systems use standard materials.

### Launch at Login

Move BarPin to Applications, click the pin, then open the gear in the lower-right corner (⌘,). **Launch at Login** is off by default. When enabled, only the menu bar icon appears at login. Click it to open the panel. You can turn this off at any time without affecting your app rules.

The switch reflects the current macOS login item status. If approval is required, choose **Open Login Items…** to allow BarPin in System Settings, or cancel the request in BarPin. Turn off Launch at Login before uninstalling.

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

Preferences and login item logic live in `Sources/BarPinCore`. The menu bar app and views live in `Sources/BarPin`. RuleChecks uses a temporary preference domain and a simulated login item to test round trips, idempotence, isolation, unexpected types and approval states. Redact personal paths, account details and app lists from bug reports.
