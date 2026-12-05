# Duel Buddy — 0.1.4 (development build)

Version 0.1.4 changes the displayed app name and distribution filenames to Duel Buddy. Existing bundle identifiers, URL scheme, internal Xcode target names, and local storage path are retained for update compatibility. No change to the duel controls or match tracking.

Native iPhone Life Point scoreboard, match tracker and improvement journal. Requires iOS 17 or newer. No backend, accounts, purchases, ads or network access inside the app.

## 0.1.3 control update
- Both full totals stay side by side; tap either total to select and highlight that player. One centered +/− pair is disabled until a player is selected. One shared Undo reverses the latest actual LP change.
- Tap + or − to open a focused amount field with a green Add or red Subtract confirmation directly below. The keyboard Return/Done shortcut also submits. Cancel leaves LP unchanged. The selected player remains highlighted until the other is selected, a new game begins, or the app process restarts.
- Lock Screen and expanded Dynamic Island selection use a LiveActivityIntent; +/− open the amount-entry sheet in the app. Arbitrary text entry is not available inside a Live Activity. Authentication and free-signing behavior require device testing. Compact Dynamic Island remains display-only.
- The main app and Live Activity share selection through the host app process; match/game scoping prevents a previous game's selection or links from modifying a new game. Selection is transient; saved match data is unchanged.

## What is included
- Two 8,000 LP counters; custom damage/healing via +/−, shared undo and change history.
- Best-of-three game recording, manual official match outcome (including draws and unfinished matches), per-game turn order and notes.
- Your deck, version, opponent archetype, event/round, die roll won/lost/unknown, post-match notes and improvement tags.
- Searchable/editable match history and JSON backup export through the iOS share sheet. Backup import and CSV export are not implemented yet.
- Win rates by matchup, deck/version, time period, die roll, turn order and game number; improvement tag frequencies. Draws count in the denominator and unfinished games/matches are excluded. Unknown roll and turn results are excluded from their respective split. Match result is explicitly recorded rather than inferred from LP.
- Adjustable round countdown (default 50 minutes, not a claim about any specific tournament's time limit).
- Live Activity and Dynamic Island extension with +/− deep links to the amount-entry sheet and one shared Undo. The main app handles arbitrary amounts. The user must authenticate to use buttons; iOS may limit visibility and lifetime. No App Group or push notification entitlement is used: LiveActivityIntent is intended to run in the host app process and update local storage and ActivityKit. This design still needs a real-device test with free signing.

## Windows build: free-tier route (experimental)
1. Create a GitHub account if needed. Create a new **private** repository, e.g. `duel-buddy`. Extract this ZIP and upload the contents of the `DuelBuddy` folder, keeping the folder layout. Ensure `project.yml`, `codemagic.yaml`, `build-unsigned.sh`, `App`, `Core`, `Shared`, and `Widget` are at repository root. To include hidden workflow files, use GitHub Desktop or Git from Windows instead of browser upload if necessary. No Apple credentials belong in the repository.
2. Create a personal Codemagic account at https://codemagic.io/ and connect the repository. Use the YAML configuration and select `duel-lp-unsigned`. The personal free tier advertises 500 M2 build minutes per month (https://docs.codemagic.io/billing/pricing/). Verify your account's limits and do not enable paid usage if you want zero cost. No Apple Developer account connection is required for this unsigned build.
3. Start a build. The script installs XcodeGen if needed, generates `DuelLP.xcodeproj`, builds both the app and the extension without signing, verifies the extension is embedded, and packages `dist/DuelBuddy-unsigned.ipa`. Download that artifact if the build succeeds. Alternative: use the included GitHub Actions workflow (Actions > Build unsigned iPhone app > Run workflow). Check macOS runner billing before starting; public repositories expose the source and standard hosted runners are generally free there. Do not make a private repo public unless you want to.
4. Download Sideloadly for Windows from https://sideloadly.io/ only. Follow its current Apple device driver instructions. Connect iPhone over USB, unlock it, trust your computer, select your device and the unsigned IPA. Sign with your own free Apple Account in Sideloadly; never share credentials in chat or GitHub. Leave app extensions enabled if the tool offers that choice. The app and its widget extension must both be provisioned and signed correctly, with matching parent/extension bundle identifiers.
5. Follow any iPhone prompts for trust and Developer Mode (Settings > Privacy & Security > Developer Mode, if required). Open Duel Buddy, start a match, and select Show on Lock Screen. Verify Live Activities are enabled in iOS settings. Free signing expires after seven days; refresh with the same Apple Account and bundle identifier before expiration. Avoid deleting the app unless you have a backup.

### Installation blocker / fallback
Free signing of embedded widget extensions and the Live Activity behavior is not guaranteed. If signing fails or the widget is stripped, the primary Lock Screen feature will not work. Do not treat an app-only installation as success for that requirement. Save the exact build/signing error and return it for troubleshooting; do not pay for a membership unless you choose to. The source does not require a paid developer membership to build unsigned. There is no signed IPA included, and no device installation has been performed.

## Test checklist
- Start new match; both LP are 8,000; verify +/− are disabled, select opponent, tap −, enter 2350 and tap red Subtract; select your total, tap +, enter 500 and tap green Add; undo twice; test invalid amounts and clamp at zero.
- Enter opponent deck, deck version, event, die roll result. Record each game's first/second turn order, result and notes; finish the match with official outcome and tags.
- Quit and reopen; check persistence and stats. Search history, edit a note, export a JSON backup.
- Start a second match, activate Live Activity, verify scores on Lock Screen and Dynamic Island. Tap opponent total to select it, then tap −, authenticate if required, confirm amount entry opens with the keyboard and red Subtract button; submit and verify the activity updates. Test Undo from the Live Activity after authentication. Verify the main app and history reflect the changes, including after app termination/relaunch. Confirm activity ends when match is saved.
- Confirm the timer reaches zero and a new match resets LP. Confirm that unfinished results do not affect win-rate denominators.
- Check layout on physical device, app extension signing, and persistence after a seven-day signing refresh.

## Development verification
The Foundation-only model tests were compiled and executed successfully on Linux using Swift:

```sh
swiftc Core/Models.swift Shared/LPEntryRequest.swift Tests/main.swift -o /tmp/duellp-tests
/tmp/duellp-tests
```

Swift source syntax was parsed and build YAML parsed. SwiftUI, ActivityKit, AppIntents, WidgetKit and the Xcode build itself require macOS/iOS SDK and have not been type-checked, compiled or tested on device here. The first cloud build may require fixes. There is no app icon yet. A JSON export is a backup file, not an in-app restore feature in this release.

## Apple documentation
- https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities
- https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities
- https://developer.apple.com/documentation/appintents/liveactivityintent

This is an independent personal project, not affiliated with Konami.
