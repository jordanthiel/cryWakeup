# cryWakeup

An iOS app that keeps listening through the night, detects sustained crying via
the microphone, and fires an urgent local notification on your iPhone (which
mirrors automatically to a paired Apple Watch) so you wake up.

**Detection**: a simple decibel-threshold check — if the mic level stays above
a configurable threshold for a configurable duration, it's treated as a cry
event. No cloud services, no ML model, nothing leaves your phone.

## How it stays listening in the background

iOS suspends backgrounded apps by default. This app declares the `audio`
background mode and keeps an active `AVAudioSession` + `AVAudioEngine` running
continuously — including looping an inaudible tone out the output node, which
is what makes iOS treat it as an active "audio" app rather than a suspended
one. This is the same technique used by background dictation and baby-monitor
apps, and it's the most reliable option available without a jailbreak.

**Hard limit you can't work around**: if you force-quit the app from the app
switcher (swipe the card away), iOS will not relaunch it in the background —
listening stops for good until you reopen the app. Just background it
normally (Home button / swipe up without opening the app switcher). Also keep
your phone charged overnight and avoid Low Power Mode, which can throttle
background activity.

## Project setup (do this once, in Xcode on a Mac)

This repo contains the Swift source files but not a generated `.xcodeproj` —
Xcode's project creation wizard is the most reliable way to get a valid,
signable project shell, so:

1. Open Xcode → **File → New → Project → iOS → App**.
2. Product Name: `CryWakeup`. Interface: **SwiftUI**. Language: **Swift**.
   Uncheck "Use Core Data" / "Include Tests" (not needed).
3. Save it so the generated `CryWakeup/CryWakeup` folder sits where this
   repo's `CryWakeup/CryWakeup` folder is (or just create it anywhere and
   copy these files in — either works).
4. In Finder/Terminal, copy these files from this repo into the Xcode
   project's `CryWakeup/CryWakeup` group folder, replacing the
   auto-generated `ContentView.swift` and `CryWakeupApp.swift`:
   - `CryWakeupApp.swift`
   - `AudioMonitor.swift`
   - `NotificationManager.swift`
   - `ContentView.swift`
   - `SettingsView.swift`
   - `Info.plist`
   - `CryWakeup.entitlements`
   Then drag any files Xcode doesn't already see into the project navigator
   (make sure "Copy items if needed" is unchecked, since they're already in
   place, and the CryWakeup target's checkbox is checked).
5. Select the project → target `CryWakeup` → **Signing & Capabilities**:
   - Set your **Team** (needs a free or paid Apple ID signed into Xcode).
   - Click **+ Capability** → add **Background Modes** → check **Audio,
     AirPlay, and Picture in Picture**.
   - Click **+ Capability** → add **Critical Alerts** (this wires up the
     entitlement file; it stays inert until Apple approves it — see below).
6. Target → **Build Settings**, confirm `Info.plist File` points at the
   `Info.plist` you copied in (or merge its two keys —
   `NSMicrophoneUsageDescription` and `UIBackgroundModes` — into whatever
   Info.plist Xcode generated, via the target's **Info** tab if you prefer
   the GUI).
7. Plug in your iPhone, select it as the run destination (not Simulator —
   background audio and a real mic don't behave meaningfully in the
   Simulator), and Run.

## Requesting the Critical Alerts entitlement

Critical alerts bypass silent mode and Do Not Disturb and play at a forced
volume — this is what you actually want for a "wake me up" alarm. Without it,
CryWakeup still sends a normal high-priority (time-sensitive) notification
that works fine as long as your phone isn't muted/in Do Not Disturb, and the
app automatically falls back to that until the entitlement is granted.

To request it:
1. You need an Apple Developer account (free accounts can sign and run on
   your own device, but the Critical Alerts entitlement itself requires
   enrolling in the paid Apple Developer Program).
2. Submit the request form at developer.apple.com (search "Request Critical
   Alerts entitlement" in Apple's developer documentation/support), briefly
   describing the safety use case (a personal baby-monitoring wake alarm).
3. Approval isn't guaranteed and can take time. Once granted to your Team ID,
   the app will automatically start using it — no code changes needed.

## Testing before you rely on it

- Use the **gear icon → Send Test Alert** button to confirm a notification
  appears on your iPhone's Lock Screen and mirrors to your Apple Watch.
- Play a real baby-crying recording near the mic at your configured
  threshold (Settings) to confirm detection fires.
- Background the app (don't force-quit) and repeat after a few minutes to
  confirm it still fires while backgrounded.
- Tune the threshold/sustained-duration/re-alert interval in Settings to
  match your room's noise floor — start conservative and adjust based on
  false positives/negatives over a few nights.
