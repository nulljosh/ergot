# Ergot for Mac

SwiftUI, macOS 13+ and iOS 17+, xcodegen. The app lists the lab's discoveries from `../ledger/discoveries.json` (bundled, and refreshed from GitHub on launch) and checks each report live: OEIS edits read in review or accepted, ClinicalTrials.gov cells read still wrong or fixed. It only reads; sending a report stays a manual step.

- Build and test: `xcodegen generate && xcodebuild -project Ergot.xcodeproj -scheme Ergot -derivedDataPath build test`. The xcodeproj is generated, never committed.
- Screenshots without launching: `TEST_RUNNER_SHOT=<folder> TEST_RUNNER_CATALOG=$PWD/../ledger/discoveries.json TEST_RUNNER_LEDGER=$PWD/../ledger/ledger.json` on the same test command renders every screen at several window sizes.
- App Store listing: the text is in `store/metadata/`, one folder per version. Add `TEST_RUNNER_STORE=1` to the screenshot command for the five Mac pictures (`store-*.png`, 2560 x 1600, live statuses, so it needs the network). iPhone and iPad pictures: `sh scripts/store-pictures.sh <folder>` from the repo root, on a Mac with working simulators. Joshua said not to submit yet.
- `Tests/ClickTests.swift` presses the real buttons in an off-screen window, so it needs no Accessibility permission. Make a pressable row with `.press`, not `.onTapGesture`: on the Mac a tap gesture can't be pressed by VoiceOver.
- "Fieldbook" lists the 92 fields and their questions from `../ledger/fields.json` (bundled, not refreshed).
- A new discovery is a new row in `../ledger/discoveries.json`; its `level` uses the ledger's words. Checks run on launch and every half hour while the app is open (Joshua asked for this on 2026-12-13).
- Titles and the first paragraph of every result are plain English, from `title` and `text` in `ledger/simple.json` (`scripts/ledger-json.py` puts them on the row). The technical claim sits folded under "The exact claim". `scripts/tests/test_ledger_json.py` fails on jargon.
- `Account.swift` is the shared jaybulb account (api.jaybulb.com), optional, and syncs only the read marks, in `user_metadata.ergot_marks`. Email links land on `landing/account/`. Deleting it deletes the account for every app. Test it against a local API only: see `testAccountSync`.
- "Change reading age" (or "Explain it simply", for a row with no plain text yet) asks `ergot.jaybulb.com/api/plain` (`worker.js`) and runs only when someone presses it. Readers of 14 and under get the text in `ledger/simple.json` at once.
- The splash objects come from `scripts/splash-art.py`.
- The logo and icon are the ergot mascot, drawn by `scripts/brand.py`; `scripts/brand-png.py` renders the PNGs. Colours are Apple's system ones.
- OEIS search and entry pages (`Sequences.swift`) use its `fmt=json` search; no match comes back as `null`. Live check: `TEST_RUNNER_LIVEOEIS=1`.
- `Lab.swift` holds the "Try it" screens. The gene numbers are the site's own `biology/landing/results.json` and `study.json`; the proofs are read out of `landing/proofs/index.html` into `ledger.json` by `scripts/ledger-json.py`, so edit the page, not the app.
- OEIS has no API for comments or profiles: `OEIS.swift` and `mcp/ergot_mcp.py` read its public history page, which is not in date order. The threads are in the Messages tab; an edit going in is a new message too. "Needs a reply" means still in review and an editor spoke last. Web sheets are limited to oeis.org and github.com.
- `Reply.swift` is the chat, the composer, sign-in and new-message alerts. OEIS can't be posted to by an app, so `OEIS.fill` types the reply into OEIS's own discussion box and the person presses Save. It never touches a box that edits the sequence (`testScriptsFillOnlyTheRightBox`). Sign-in is native: the email goes into OEIS's form and the emailed link is pasted back.
- The bar along the bottom (`TabBar`) is Results, Messages, You. You is the only place to sign in.
- "In plain words" uses the on-device model (macOS/iOS 26). Give it only the glossary words the note uses, or it recites them; `TEST_RUNNER_LIVEPLAIN=1` prints what it says.
- Headlines come from `ledger/simple.json` and `ledger/discoveries.json`; write them for someone with no maths ("tiny computer", not "machine").
- Don't set `TEST_RUNNER_SHOT` on a click-test run: it draws text fields as pictures and they fail.
- 2.4 on is signed with the Developer ID and notarized, from the Mac Mini: build Release with `CODE_SIGN_IDENTITY="Developer ID Application: Joshua Trommel (QMM486NPYC)" OTHER_CODE_SIGN_FLAGS=--timestamp`, zip with `ditto -c -k --keepParent`, `asc notarization submit --file Ergot.zip --wait`, `xcrun stapler staple`, zip again.
- Real iPhone: `IPHONE-CHECKLIST.md` is the test list to run on a phone. Results go in the issue.
- iPhone pictures: the simulators on the iMac are broken, so `gh workflow run app.yml` walks the app on a GitHub Mac (`UITests/Tour.swift`) and uploads `ios-shots`. The dark shot still comes out light: setting the appearance from the test did not take.

## The film
`scripts/film.sh <work folder>` reshoots the landing page film and pictures from the real views, with live statuses. Run it when a screen changes.
