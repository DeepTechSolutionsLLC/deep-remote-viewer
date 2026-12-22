# DeepTailRemote viewer proposals

UX-01 through UX-03 and UX-09 through UX-11 were accepted for main on 2026-12-23. See [DS-012 through DS-014](../DOWNSTREAM.md#ds-012--mac-sharing-panel-device-cards-and-settings). UX-04 through UX-08 are proposals. Use [layout B, Side by side](main-page-wireframes.html) for the Mac main window and its compact layout. The [earlier design](mac-redesign-wireframe.html) remains a reference for Settings and proposed viewer features. The [earlier viewer study](viewer-wireframe.html) also covers mobile.

## Extending the design

Choose the destination by asking which device the action changes.

- **My Devices** is a vertical list of cards. Put the browser picker in the list header. Keep the name, route, latency or last-seen time and read-only Remote Unlock status on each card. Put Copy Link and the appropriate primary action (Connect, Show or Wake) on the card. Resolve actions by device ID after refreshes.
- **Share This Mac** owns local access, permissions, QR codes and Tailscale or LAN / VPN sharing. Keep sharing visible beside the cards, or above them at widths of 540 points and below. Its local Remote Unlock switch uses the same installation and removal confirmations as Settings. Keep it separate from peer details. Never present a peer's status as a local switch.
- **Settings** replaces the content in the same window. Use This Mac for host preferences and Viewer for preferences on the controlling Mac. A frequent choice such as the browser can also appear above the device cards. Both controls must share the same stored preference.
- **Active viewer** owns controls that depend on the current session. Keep phone layout and gesture preferences on the phone.

Add a stable UX ID below with scope, placement and acceptance checks. Update the [wireframe](main-page-wireframes.html) when navigation or layout changes. Only expose working controls in the app. Reuse [HubWorkspace](../macos/Sources/TailRemote/UI/HubWorkspace.swift), [DeviceOutline](../macos/Sources/TailRemote/UI/DeviceOutline.swift) and [SettingsView](../macos/Sources/TailRemote/UI/SettingsWindow.swift). Check wide and compact layouts, translated labels, keyboard access, and missing or stale data. Add behavior tests and extend the [GUI harness](../macos/Sources/TailRemote/UI/UITestHarness.swift) for new flows.

## Regression checklist

DS-012 covers UX-01, UX-10 and UX-11. DS-013 covers UX-03. DS-014 covers UX-02 and UX-09. Acceptance for main does not imply a published release.

| ID | Try in the macOS app | Expected result |
| --- | --- | --- |
| UX-01 | Use the title bar, menu bar or ⌘, to open Settings. Resize and return to My Devices. | The same window shows General, Remote Unlock and Browser. At narrow widths a picker replaces the Settings sidebar. Launch at Login is under General. Future pages stay hidden. |
| UX-02 | Use the Remote Unlock switch in the sharing panel, then cancel. Click its label to open Settings. | No change occurs on cancellation. The action affects the local Mac. Registration, pending approval and removal are separate states. The app reports macOS registration status, which does not prove the daemon can unlock a locked session. |
| UX-03 | Copy a peer link, choose a browser, then reopen the app and connect. Change the selection back to System Default. | Copy Link leaves the browser closed. The browser selection persists across peers and launches. If a selected browser disappears, the app offers reselection. Window reuse is optional and limited to the selected browser. Chromium app mode is preserved for supported browsers. |
| UX-09 | Compare an updated Mac with an older or offline peer. Expand Remote Unlock on each card. | Each card shows the reported registration state or Unknown. Expanding it explains the state without changing either machine. |
| UX-10 | Refresh, switch sharing networks, enlarge the QR code and resize across 540 points. Open Settings and return. | The sharing panel moves above the cards at compact widths. A change of device order never redirects an action. Missing permissions show setup controls and hide sharing links. |
| UX-11 | In General choose Dark, Light, then System. Resize, reopen and relaunch the app. | The window updates immediately, remembers the selection and follows macOS when System is selected. The Settings title and form share a background. |

### Verification on m4mini

On 2026-12-23, `mise run test` passed 188 Swift, 125 JavaScript and 13 Python tests plus web minification. [Hub tests](../macos/Tests/HostHTTPServerTests/HubWorkspaceTests.swift) cover card identity, refresh, stale actions, service reporting, missing permissions, QR invalidation and the 540-point breakpoint. A new test initially inherited the Mac’s permission grants. Explicit permission fixtures fixed it and the complete rerun passed.

`mise run dev` launched the signed debug app from `macos/.build`. Signature verification and `python3 tests/macos/ui_smoke_fuzz.py --app macos/.build/DeepTailRemote.app` passed with 240 fuzz steps and no new crash reports. The smoke test checked sharing and browser control placement at 740 and 500 points, network changes, the port popover, Settings and appearance. An additional 400-step run on the Swift debug executable passed with seed 42891. I checked sample data in wide and compact layouts, including French labels, permission setup and LAN controls. The local device endpoint reported desktop hardware and enabled service registration on the latest launch. Registration alone does not establish lock-screen access.

[Settings tests](../macos/Tests/HostHTTPServerTests/SettingsTests.swift) check appearance persistence, simulate service changes and use an isolated pasteboard. [Browser tests](../macos/Tests/HostHTTPServerTests/ViewerBrowserTests.swift) cover routing and preferences with isolated defaults. Scanning the new QR presentation with a physical phone, two-Mac status changes, live service registration and removal, locked sessions, login window and reboot access, external browser launch and window reuse against a real peer remain unverified.

## Feature log

| ID | Placement and proposed behavior | Verify before marking complete |
| --- | --- | --- |
| UX-01 | My Devices → Settings (⌘,). General and Remote Unlock are under This Mac. Browser is under Viewer. Reserve Viewer for future Keyboard and Windows pages and Support for future Diagnostics. | Check narrow windows, long translations, keyboard navigation and section shortcuts. |
| UX-02 | Sharing panel and Settings → Remote Unlock. Show service status and explicit Install or Remove with confirmation. Explain administrator approval and password entry. Keep Launch at Login separate. | Check cancellation, failure, service health, removal and locked-session access. Test login window and reboot separately before making claims. |
| UX-03 | My Devices → Open in. Device card → Copy Link and Connect. Browser preference applies across devices on the controlling Mac. Default to the system handler. Persist the selected browser by bundle ID. | Check copied peer URL, restart, missing browser, default browser changes and reuse only in the selected browser. |
| UX-04 | Viewer → Keyboard on controlling Mac. Opt in to forwarding. Show Accessibility status, active destination and pause. Keep app switching and quit local by default. | Test ordinary tabs and standalone windows, two peers, address bar, focus loss, revoked permission, pause and disconnect. Reject unverified focus and avoid duplicate keys. |
| UX-05 | Mobile → Desktop alignment. Top by default in fit mode, with Center available. Reserve space below for keyboard and controls. | Check portrait, landscape, keyboard open and close, safe areas, zoom, pan and pointer coordinates in Safari and installed PWA. |
| UX-06 | Mobile → Swipe shortcuts. Start with a customizable strip below the desktop. Previous and next app are examples. Allow disabling or remapping. | Check accidental activation, OS edge gestures, one-finger input, two-finger scroll and pinch, and existing three-finger pan. |
| UX-07 | Device card → Start with and Viewer → Windows. Search remote windows and bring one forward. Only show a list after authorization. Single-window streaming would be a separate decision. | Confirm intended scope. Check duplicate titles, minimized or closed windows, multiple displays and permissions. Only expose titles to an authorized session. |
| UX-08 | iOS Home Screen. Render each host name into the icon alongside the existing mark. Retain a readable name below. | Install two hosts on one iPhone. Check long names, cached icons, rename and reinstall. |
| UX-09 | Device card → Remote Unlock. The Mac host includes `remoteUnlockStatus` in the existing non-direct `/api/device` response. Map enabled, disabled and pending to macOS registration. Treat offline, absent and unrecognized reports as unknown. | Check mixed versions, transitions, local versus remote labels and omission on the direct LAN / VPN endpoint. |
| UX-10 | Layout B replaces the selection sidebar and diagram. Show sharing and device cards together. Stack sharing above the list at 540 points or less and while setup permissions are missing. Use Tailscale as the route label when the path is unknown. | Test refresh and disappearance during actions, empty discovery, incoming control, wake, permission prompts, QR sharing and keyboard navigation. |
| UX-11 | Settings → General → Appearance. Persist System (default), Light or Dark for the Mac app. System clears the app override. | Check launch, live changes, light and dark system settings, compact width, and localized labels. |

## Reference for UX-04

[Upstream #66](https://github.com/LewisOrton/tailremote/issues/66#issuecomment-7725035550) links to [anwarulislam/tailremote PR #1](https://github.com/anwarulislam/tailremote/pull/1). Reviewed [native forwarding](https://github.com/anwarulislam/tailremote/blob/9542990c140220fd0a13d64b335894fe00cb6f19/macos/Sources/TailRemote/Platform/ViewerShortcuts.swift) and the corresponding web changes by source inspection only. The native event tap checks the active browser, focused element and enclosing web origin against a trusted route. The web viewer decodes the forwarded events. A matching window title alone is insufficient. Evaluate compatibility with older hosts and unsupported browsers. Leave the contributor's packaging and workflow out.

## Moving a proposal into the registry

1. Keep the UX ID stable. Link any future implementation issue or PR here. Record decisions separately from test results.
2. Recheck upstream before implementation. If upstream already covers the request, link it and close the proposal once verified.
3. After user testing and approval, update [DOWNSTREAM.md](../DOWNSTREAM.md) in the same change. Extend an existing entry only when the scope matches (review DS-004 for icons and DS-006 for isolation). Otherwise allocate the next free DS number. Link both ways.
4. Record rationale, scope, affected files, upstream disposition, removal conditions, actual test evidence and untested cases. Keep implementation, local verification and release status distinct.
