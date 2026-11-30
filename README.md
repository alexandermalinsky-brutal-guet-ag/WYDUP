# WYDUP

**No plans? Now you do.**

WYDUP is an activity-based social app for teens aged 13–19 on the Swiss Riviera: Vevey, La Tour-de-Peilz, Clarens and Montreux. It shows what's on nearby and who's going, and lets you join a small group chat before you show up, so you never have to walk in alone.

This is the iOS prototype (SwiftUI) our team built for the Eastwood Montreux Hackathon 2026. It's a demo. The events are real local events from November and December 2026, but the teens, chats and accounts are made up. There's no backend and no location tracking: nothing leaves the phone.

![A frame from the WYDUP commercial: four mascots on a basketball court under the line "Never walk in alone."](Commercial/stills/t21.0.png)

## What's in the app

- **Discover**: a map of the Riviera with live hot spots, and plans picked for you. Filter by time, price, area and your interests, and switch on parental control to see only plans made for your age.
- **Event pages**: dates, where you meet, what to expect, and who's going with what you have in common. Tap **I'm in** to join the group chat.
- **Chats**: group chats for the plans you've joined, with ice-breakers to get things going.
- **People**: teens nearby who like the same things. Wave to say hi, and message people once you've met them at an event.
- **Three account types**: teen, event organiser, and school or institution. Only organisers and schools can post events.
- **For organisers**: an ID check at sign-up (skippable in the demo), creating and editing events, adding new places, and a count of how many teens are going, never who.
- **Safety by design**: verified teens, public meeting places only, no live location, messages only between people who've met, and report and block on every profile, plan and chat.

## Run it

You need a Mac with Xcode and an iOS simulator. The app runs on iOS 17 and later.

- If your Xcode has a matching simulator runtime, open `WYDUP.xcodeproj` and press Run (⌘R).
- Otherwise, use the build script (Apple silicon Macs). Open the Simulator app, start an iPhone, then from this folder run:

  ```bash
  ./build_sim.sh
  ```

  It compiles the app with `swiftc`, installs it on the booted simulator and opens it. The build goes to `$TMPDIR/wydup-build`. We added the script because our Xcode 26.2 only had the iOS 18.6 simulator runtime, and its Run button wanted the iOS 26.2 platform.

## Try the demo

As a teen, in about a minute:

1. On the welcome screen, tap **I already have an account** to skip sign-up.
2. On **Discover**, open a plan from **Picked for you**.
3. Scroll to **Who's going** to see who'll be there and what you have in common.
4. Tap **I'm in**, then **Say hi in the group chat**, and try an ice-breaker.

As an organiser, go to **Me › Demo: switch to organiser view**. In **My events** you can create, edit and delete events, and add a new place.

To start over, go to **Me › Reset demo**. To see the full sign-up, tap **Get started** on the welcome screen and pick an account type.

The events use their real dates, so each one drops off the map once it's over.

## Languages

The app is in English and ready for French. All its text is in `WYDUP/Localizable.xcstrings`, and French is already a project language: open the catalog in Xcode, select French and fill in the translations. Until then, iPhones set to French show English.

## The commercial

`Commercial/` holds the 30-second animated ad starring the app's mascots. `Commercial.swift` draws every frame with SwiftUI, reusing the mascot code in `WYDUP/Mascot.swift`, and encodes an H.264 video with AVFoundation. The video files aren't in this repo, so render them yourself:

```bash
Commercial/render.sh stills    # keyframes in Commercial/stills/
Commercial/render.sh video     # 1080p MP4
Commercial/render.sh video4k   # 4K MP4
```

The voice-over script is in `Commercial/voiceover.md`, with a plain-text copy in `voiceover.txt`.

## Code map

| File | What it does |
|---|---|
| `WYDUP/WYDUPApp.swift` | App entry point and the floating tab bar |
| `WYDUP/Theme.swift` | Colours, type, buttons, chips and avatars |
| `WYDUP/Mascot.swift` | The mascot characters and the app logo, drawn in code |
| `WYDUP/Models.swift` | People, places, events, dates, towns and filters |
| `WYDUP/DemoData.swift` | The real events and places, and the made-up teens |
| `WYDUP/AppState.swift` | Accounts, filters, matching, joining, chats, messages and blocking |
| `WYDUP/Views/` | One file per screen |
| `build_sim.sh` | Builds the app and opens it on the simulator without Xcode's Run button |
| `Commercial/` | The commercial's renderer, render script and voice-over |

## Credits

Built by team WYDUP at the Eastwood Montreux Hackathon 2026. Event details come from the organisers' public listings, including the Ville de Vevey, Montreux Noël and the Château de Chillon.

## Licence

All rights reserved. You're welcome to look and to try the app, but you may not copy, reuse or adapt the code, the designs, the mascots, the name or the idea without our written permission. See [LICENSE](LICENSE).
