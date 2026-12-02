<p align="center"><img src="docs/images/icon.png" width="128" height="128" alt="Clavimo icon: a keycap and a mouse outline linked like two chain links"></p>

# Clavimo

**Keyboard and mouse rules for macOS.**

Clavimo is a native, open source menu bar app that remaps keys and combines your keyboard, mouse and trackpad into shortcuts. Swap Command and Option, switch Spaces with Fn + click, open Mission Control with a side mouse button, middle-click with a three-finger tap, go back with Fn and a three-finger swipe, or reverse the mouse wheel and the trackpad independently. Rules are created in a visual editor, stored in a readable JSON file, and processed locally on your Mac.

> **Project status: 1.0.** Clavimo is used daily by its maintainer on one Mac. Features marked **Experimental** below are complete and covered by automated tests, but have not yet been verified on real hardware; the checklist in [docs/testing.md](docs/testing.md) tracks that. See [Compatibility](#compatibility-and-limitations) before relying on it.

<p align="center">
  <img src="docs/images/overview-light.png" width="49%" alt="Overview: status card with the remapping switch, rule and device counts, and quick actions">
  <img src="docs/images/rules-dark.png" width="49%" alt="Rules in dark mode: each rule drawn as keycaps, mouse buttons and actions, with a sentence explaining it">
</p>

## Features

| Feature | Status | Notes |
| --- | --- | --- |
| Swap or remap keys, including left and right Command, Option, Control and Shift separately | Available | Verified in daily use on a built-in MacBook keyboard. Fn cannot be remapped. |
| Caps Lock as Escape, Control or Hyper (⌃⌥⇧⌘) when held, with Caps Lock on a double tap | Experimental | Clavimo moves Caps Lock to F18 at the keyboard level while these rules run and restores it when remapping stops. |
| Tap or hold any key: one output when tapped, another when held (home row modifiers, Space or Tab layers); taps on modifier keys alone (for example 英数/かな on Command) | Experimental | Misfire protection for typing: same-hand keys and fast typing always type the letter. |
| Layers: keys that do something else while a layer key is held or switched on, with the active layer shown next to the menu bar icon | Experimental | |
| Combos (keys pressed at the same moment), key sequences after a leader key with an on-screen list of next keys, one-shot modifiers | Experimental | A combo key is held back for up to 50 ms while typing. |
| Modifiers tapped together (for example ⌘ + ⇧ pressed and released alone) as a trigger | Experimental | Shortcuts with the same modifiers keep working. |
| Keyboard rules limited to a keyboard input source (layout) | Experimental | |
| Modifier + mouse button (including Fn, and left or right click with explicit opt-in) | Experimental | Ordinary clicks are never affected. |
| Letter key + mouse button, with a choice of how the letter is buffered | Experimental | The letter may be slightly delayed while typing; see [leader policies](docs/configuration.md#leader-policies-for-key--mouse-button). |
| Actions: next and previous Space, Mission Control, application windows | Experimental | Uses the macOS Control + Arrow shortcuts, which must be enabled. |
| Reverse the mouse wheel without changing the trackpad | Available | Verified in daily use with a USB Logitech G102. |
| Scroll distance per axis: system, accelerated, a fixed number of lines or pixels per notch, or smooth scrolling that glides each notch like a trackpad | Experimental | Applies to all mouse wheels; per-device scrolling is not supported yet. |
| Pointer acceleration off for one mouse, the trackpad keeping its acceleration | Experimental | Set per mouse in Mouse & Scrolling; switching it or Clavimo off gives the mouse back to macOS. |
| Trackpad gestures: taps with 2-5 fingers, tip taps, swipes with 3-5 fingers, optionally with a held key | Experimental | Uses Apple's private MultitouchSupport framework, like other gesture tools; reading touches was verified on a built-in trackpad. macOS keeps its own gestures, so overlapping movements do both. |
| Trackpad clicks with 3-5 fingers or in a corner (also with tap to click) | Experimental | The click is replaced by the action. |
| Turn two fingers like a knob (for example volume or brightness), and give a gesture different jobs on the left, right, top or bottom half of the trackpad | Experimental | Trackpad scrolling is held still while fingers turn. |
| Trackpad scrolling separate from the mouse: direction per axis, speed, momentum on or off | Experimental | Also applies to Magic Mouse. |
| Actions: click a mouse button, keyboard shortcut, open an app, media and volume keys, choose an item in the frontmost app's menus | Experimental | Available to every rule with an action. Menu items are chosen by their titles, in the app's language. |
| Action compass: up to eight actions around the pointer, picked by moving towards one while a key or mouse button is held, or from a panel; pages per app, nested compasses, templates | Experimental | Reads the pointer position only while a compass is open. |
| Side mouse buttons (3 and up) running an action on their own | Experimental | Without modifiers the button no longer does its usual job. |
| Rules limited to apps or excluded from apps | Experimental | |
| Rules limited to one keyboard or mouse | Experimental | Works without a driver by asking devices which one is pressing the key; if that is ambiguous, the rule does not apply. Identical devices cannot be told apart. |
| Ready-made setups for a MacBook trackpad and a mouse with side buttons, recommended for the connected hardware, switched on and off in one click | Experimental | Changes that would clash with your own rules are left out, with the reason. |
| Visual rule editor with key recording, rule templates and a live preview in words | Experimental | |
| Profiles that inherit the Default rules, switched from the menu bar | Experimental | |
| Export, import with a preview of the changes, and restoring the previous configuration | Experimental | |
| Paste rules written by an AI assistant (or copied from anywhere) straight into Clavimo, with a preview of the changes | Experimental | |
| Diagnostics: event tap health, processing time, and an opt-in input inspector kept in memory only | Experimental | |
| First-launch guide for permissions, devices and a first rule | Experimental | |
| Pause for 5 minutes, 1 hour or until resumed; emergency disable and safe mode | Experimental | |
| English, Polish and German interface | Available | Follows the macOS language setting. German is new in 1.2.3. |
| Launch at Login, automatic pause while another macOS account is active | Experimental | Multi-account behavior not yet verified on hardware. |
| Per-device pointer speed and scrolling, mouse button drag gestures, pinch and edge gestures, window actions, macros, importing other apps' settings, more languages | Planned | |
| Remapping at the login window or before FileVault unlock | Unsupported | macOS does not allow it for apps like Clavimo. |

**Available** means implemented, covered by automated tests and verified on real hardware. **Experimental** means implemented and covered by automated tests, but not yet verified on hardware, so it may not work everywhere. **Planned** features do not exist yet.

## Requirements

- macOS 14 Sonoma or later. Tested so far only on macOS 27.2 on Apple Silicon. Builds include Intel (x86_64) code, which has not been tested on an Intel Mac.
- To build: Xcode 16 or later (Swift 6).
- Permissions: **Accessibility** and **Input Monitoring**, granted per macOS account. See [Permissions and privacy](#permissions-and-privacy).

## Installation

### Download

1. Download `Clavimo-<version>.zip` from the [latest release](https://github.com/szulcmateusz/Clavimo/releases).
2. Double-click the zip and move **Clavimo.app** to your **Applications** folder.
3. Open Clavimo. macOS shows that Apple could not verify the app, because releases are **not notarized by Apple**: the project does not have a paid Apple Developer membership. Click **Done**.
4. Open **System Settings > Privacy & Security**, scroll down to the message about Clavimo and click **Open Anyway**, then confirm with your password. This is needed only once per version.

Never disable Gatekeeper or System Integrity Protection for Clavimo; it does not need it.

Releases are signed with the project's own self-signed certificate. That certificate is not trusted by Apple, but it stays the same across versions, so macOS keeps Clavimo's permissions when you update. To check that your download is intact, compare its checksum with the `.sha256` file published with the release:

```sh
shasum -a 256 Clavimo-1.0.0.zip
```

### Build from source

```sh
git clone https://github.com/szulcmateusz/Clavimo.git
cd Clavimo
scripts/setup-local-signing.sh   # optional, keeps permissions across rebuilds
scripts/build-app.sh --install   # builds and copies Clavimo.app to /Applications
open /Applications/Clavimo.app
```

`--install` copies the app to `/Applications` when that folder is writable (administrator accounts) and to `~/Applications` otherwise. Apps you build yourself are not quarantined, so Gatekeeper does not block them.

`setup-local-signing.sh` creates a self-signed code signing certificate in a separate keychain under `~/Library/Application Support/ClavimoDev`. Without it, the build is signed ad hoc and macOS forgets the app's permissions every time you rebuild.

## Getting started

<p align="center"><img src="docs/images/onboarding-1.png" width="60%" alt="The first-launch guide: welcome page listing what Clavimo does"></p>

1. **Open Clavimo.** On first launch a short guide walks you through permissions, your devices and a first rule. The Clavimo icon (a keycap linked with a mouse) appears in the menu bar. If your menu bar is full, the icon may be hidden behind the camera notch; open Clavimo again from Finder or Spotlight to show the settings window.
2. **Grant permissions.** Turn on Clavimo in **System Settings > Privacy & Security > Accessibility** and **Input Monitoring**. Clavimo notices within a few seconds; no restart is needed.
3. **Create a rule.** Pick a template in the guide, or in **Rules** click **New Rule**, choose a rule type, pick or record the keys, and click **Add Rule**. The preview at the top of the editor explains the rule in words. Rules apply immediately.
4. **Turn remapping on** with the switch in **Overview**, and decide in **General** whether it should be on when Clavimo starts.

<p align="center"><img src="docs/images/editor-light.png" width="55%" alt="Rule editor for a letter key + mouse button rule, with keycap preview and a sentence describing it"></p>

### Trackpad gestures

<p align="center">
  <img src="docs/images/trackpad-light.png" width="58%" alt="Trackpad pane: live drawing of three fingers on the trackpad, the recognized three-finger tap and the rule it runs">
  <img src="docs/images/editor-trackpad-dark.png" width="36%" alt="Rule editor for Fn + three-finger swipe left, with a warning that macOS also uses three-finger swipes">
</p>

Open **Trackpad** in the settings window. The live preview draws your fingers and names each gesture Clavimo recognizes, with the rule it would run, so you can try gestures before using them. Pick a template, such as a three-finger tap for a middle click, or create a rule with **New Rule**. If macOS already uses the same movement, the editor says so: macOS gestures cannot be blocked, so turn the macOS gesture off in **System Settings > Trackpad** first.

### Keyboard: Caps Lock, home row modifiers, layers

<p align="center"><img src="docs/images/keyboard-dark.png" width="70%" alt="Keyboard pane: Caps Lock as Escape when tapped and Hyper when held, home row modifiers with timing, and keyboard rules"></p>

Open **Keyboard** in the settings window. Choose what **Caps Lock** does (for example Escape when tapped and Hyper, all four modifiers, when held), turn on **home row modifiers** (hold A S D F or J K L ; for ⌘ ⌥ ⌃ ⇧), or add a template: arrows under the right hand while holding Space, a number pad while holding Tab, J + K for Escape, app shortcuts after tapping Right Option, parentheses on the Shift keys, or 英数/かな on the Command keys. **New Rule** creates any tap-hold key, layer key, combo or sequence. Keyboard rules pause while an app has secure typing on (a password field); the menu says which app.

### Action compass

<p align="center">
  <img src="docs/images/compass-panel.png" width="34%" alt="The action compass: eight actions around the pointer, with Next Space highlighted">
  <img src="docs/images/compass-light.png" width="58%" alt="Compass pane: eight directions with their actions, app pages and templates">
</p>

Open **Compass** in the settings window and create a compass from a template, then choose what opens it: holding a key (for example Caps Lock or F13), a side mouse button, or a trackpad gesture. Hold the trigger, move towards an action and let go; after a moment the compass shows its actions and highlights the one that will run. A short tap keeps it open instead: click an action, press 1 to 8, or press Esc. Each app can have its own actions in some directions, a direction can open another compass, and an action can choose an item from the app's menus, even one without a shortcut.

### Example: swap Command and Option

Choose **Swap two keys**, record **Left Command** as the first key and **Left Option** as the second. Both directions are created: Command acts as Option and Option acts as Command, including in shortcuts such as Command + C. Left and right modifiers are separate keys, so add a second rule for the right side if you want it.

### Example: switch Spaces with Fn + click

1. In **System Settings > Keyboard > Keyboard Shortcuts > Mission Control**, make sure **Move left a space** and **Move right a space** are enabled (Control + Left Arrow and Control + Right Arrow by default).
2. Create a **Modifier + mouse button** rule: hold **fn**, **Left Button**, action **Previous Space**. Create a second one with **Right Button** and **Next Space**.

Only clicks made while Fn is held are replaced. Normal clicks, drags and right-click menus are not affected. Mouse side buttons (4 and 5) work the same way, unless a vendor tool such as Logi Options+ already intercepts them.

## How rules work

- **Rule types:** swap two keys, remap a key, modifier + mouse button, key + mouse button, trackpad gestures and clicks, keyboard rules (tap or hold, layers, combos, sequences; set in **Keyboard**), and mouse wheel and trackpad scrolling settings.
- **Profiles:** every profile uses its own rules plus the rules of Default; a rule in a profile replaces a Default rule with the same trigger. Switch the active profile from the menu bar or the Rules pane.
- **Conditions:** only in certain apps, never in certain apps, only with a certain keyboard input source (keyboard rules), and (experimental) only for a specific keyboard or mouse. Leave them empty to apply a rule everywhere.
- **Precedence:** for mouse chords with the same trigger, the higher priority wins, then the more specific conditions. Two rules for the same key need different conditions; the most specific one wins. Conflicting rules are rejected when you save, with an explanation.
- **Letter key + mouse button** needs a buffering choice, because the letter would otherwise type before Clavimo knows a click is coming: wait briefly then type (default 120 ms), wait until the key is released, or type immediately and accept the stray character. The letter is only held back in apps where its chord can apply.
- **Unsupported rules** (for example, ones you wrote by hand with features Clavimo does not have yet) are shown as unsupported and never applied partially.

## Configuration file

Rules are stored per macOS account in `~/Library/Application Support/Clavimo/config.json`, with the previous version kept as `config.backup.json`. **General > Backup and Import** exports the file, imports one after showing what would change, and restores the previous version. You can also edit the file by hand and choose **Reload Configuration** from the menu. The format is version 1, described by a JSON schema; any future change to it will be listed in the changelog.

```sh
/Applications/Clavimo.app/Contents/MacOS/Clavimo --check-config [path]   # validate a file
/Applications/Clavimo.app/Contents/MacOS/Clavimo --list-devices          # device IDs for rules
```

- Reference: [docs/configuration.md](docs/configuration.md)
- Schema: [schema/config-v1.schema.json](schema/config-v1.schema.json)
- Example covering every rule type: [examples/example-config.json](examples/example-config.json)

## Permissions and privacy

| Permission | Why Clavimo needs it |
| --- | --- |
| Accessibility | To change, replace or suppress keyboard and mouse events. |
| Input Monitoring | To observe keyboard events and to tell devices apart for device-specific rules. |

Without them, Clavimo keeps your rules but passes all input through unchanged. Each macOS account grants permissions separately. Revoke them any time in **System Settings > Privacy & Security**.

Clavimo processes events in memory to apply your rules. It **does not record typed text, does not log key codes, and makes no network connections**: no telemetry, no analytics, no update checks. Pointer movement is never observed, and scroll events only when a wheel rule is enabled. Details: [PRIVACY.md](PRIVACY.md).

## Safety and emergency disable

- **Menu bar > Pause Remapping** (for 5 minutes, 1 hour or until you resume) or **Emergency Disable** stops all changes immediately. Keys that Clavimo was holding on your behalf are released.
- **Quit Clavimo** from the menu, or force quit it in Activity Monitor. macOS then delivers input directly again.
- If macOS disables Clavimo's event tap repeatedly, Clavimo stops and enters **safe mode** instead of retrying forever. Resume from the menu after checking for conflicts.
- When something is uncertain (permissions removed, configuration invalid, another account in use), Clavimo stops changing input rather than guessing.
- Rules can never use the left or right mouse button without modifiers, so a bad rule cannot take away normal clicking.

## Startup and multiple macOS accounts

**General > Launch at Login** registers Clavimo as a login item for the current macOS account only, using Apple's `SMAppService`. It starts quietly in the menu bar after you sign in; it cannot remap input at the login window or before FileVault unlock. If you turn the login item off in System Settings, Clavimo shows that and does not turn it back on by itself.

Each macOS account has its own rules, permissions and startup setting. When you switch to another account with Fast User Switching, Clavimo in the inactive account stops handling input and resumes automatically when you switch back. This has not yet been verified on hardware with two accounts.

## Compatibility and limitations

- **Tested:** macOS 27.2 on a MacBook Pro with Apple M1 Pro, built-in keyboard with the Polish Pro layout, and a USB Logitech G102 mouse. Everything else is untested; reports are welcome.
- **Device-specific rules are experimental.** macOS does not tell apps which device produced a keyboard event. Clavimo asks the connected devices which one currently reports the key as pressed. If two devices report it, or none does, the rule does not apply. Two devices of the same model share an ID. Devices behind a shared Logitech Bolt or Unifying receiver may not be distinguishable.
- **Caps Lock** rules work by moving Caps Lock to F18 at the keyboard level (the HID setting that `hidutil` and System Settings > Modifier Keys use). A keyboard whose Caps Lock is changed in Modifier Keys is left alone. If Clavimo stops without cleaning up, Caps Lock types nothing until Clavimo starts again or you log out. **Fn** cannot be remapped; it works as a modifier in mouse chords.
- **Tap-hold keys, combos and sequences** hold a key back for a moment while deciding; held-back keys are always delivered in their original order. Games and apps that read the keyboard directly may ignore Clavimo's keys.
- **Spaces** are switched through the macOS keyboard shortcuts, not a private API. If those shortcuts are disabled or changed, the actions do nothing.
- **Mouse wheel settings** apply to every mouse wheel; **trackpad scrolling settings** apply to trackpads and Magic Mouse (both report continuous scrolling).
- **Trackpad gestures** rely on a private macOS framework. If a macOS update changes it, gestures turn themselves off and the Trackpad pane says so; other rules keep working. macOS's own gestures cannot be blocked: turn off a macOS gesture in Trackpad settings before reusing its movement.
- **Secure input:** while a password field or another app enables Secure Event Input, macOS hides keystrokes from all event taps, so key rules pause. The menu and the Keyboard pane show which app turned it on.
- **Other input tools:** running Karabiner-Elements, LinearMouse, BetterTouchTool or Logi Options+ alongside Clavimo can apply changes twice or hide events from it. Clavimo warns when it detects some of them but never quits or changes other apps. Logi Options+ may turn side buttons into shortcuts before Clavimo sees them.

## Troubleshooting

**Rules do nothing.** Open the settings window and check the status at the top. "Permissions Required" means Accessibility or Input Monitoring is off. If you rebuilt the app without the local signing identity, remove Clavimo from both permission lists and add it again.

**A rule shows "Unsupported".** The reason is shown next to it. Edit the rule, or check [docs/configuration.md](docs/configuration.md) for what is supported.

**Switching Spaces does not work.** Enable **Move left a space** and **Move right a space** in Keyboard Shortcuts > Mission Control, and make sure you have more than one Space.

**A side mouse button is not recognized.** Check whether a vendor tool such as Logi Options+ has an assignment for it.

**A key seems stuck.** Press and release it once. If that does not help, choose **Emergency Disable** in the menu or quit Clavimo. Please report how it happened, without sharing what you typed.

**Typing or the mouse feels sluggish.** Pause remapping to compare, and quit other input tools to rule out conflicts. **Diagnostics** shows how much time Clavimo adds to each event. Letter key chords delay that letter by their window while typing; lower the window or use another policy.

**I am not sure what a rule does.** Turn on the input inspector in **Diagnostics**: it lists the last keys and buttons and what Clavimo did with them. It is kept in memory only and cleared when you leave the page.

**Reporting a problem.** **Diagnostics > Copy Diagnostic Report** copies versions, settings and measurements, never what you typed, so you can paste it into an issue.

## Development

```sh
swift test --package-path Packages/ClavimoCore
swift test --package-path Packages/ClavimoQuartz
swift test --package-path Packages/ClavimoApp
scripts/build-app.sh
```

- `Packages/ClavimoCore`: pure Swift rule engine, compiler and configuration model.
- `Packages/ClavimoQuartz`: macOS event tap backend, device attribution and the `clavimo-probe` diagnostic tool.
- `Packages/ClavimoApp`: menu bar app and settings window.

Read [docs/architecture.md](docs/architecture.md) for how events flow, [docs/decisions.md](docs/decisions.md) for the reasoning behind the design, and [docs/testing.md](docs/testing.md) for automated tests, the manual hardware checklist and latency measurements.

## Contributing

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) for setup, coding guidelines and the pull request process. Commit messages follow Conventional Commits in English. Please follow the [Code of Conduct](CODE_OF_CONDUCT.md).

Use the issue templates for bugs and feature requests. Never attach passwords, private text or key logs. Report security problems privately as described in [SECURITY.md](SECURITY.md).

Changes are tracked in [CHANGELOG.md](CHANGELOG.md).

## License

Clavimo is released under the [MIT License](LICENSE). SPDX-License-Identifier: MIT.

## Acknowledgements

Clavimo uses only Apple frameworks and has no third-party dependencies. Its requirements were informed by studying how existing open source tools approach the same problems, in particular [Karabiner-Elements](https://github.com/pqrs-org/Karabiner-Elements) and [LinearMouse](https://github.com/linearmouse/linearmouse). No code from them is included. Clavimo is not affiliated with Apple or Logitech.
