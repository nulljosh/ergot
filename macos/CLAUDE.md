# Ergot for Mac

SwiftUI, macOS 13+ and iOS 17+, xcodegen. The app lists the lab's discoveries from `../ledger/discoveries.json` (bundled, and refreshed from GitHub on launch) and checks each report live: OEIS edits read in review or accepted, ClinicalTrials.gov cells read still wrong or fixed. It only reads; sending a report stays a manual step.

- Build and test: `xcodegen generate && xcodebuild -project Ergot.xcodeproj -scheme Ergot -derivedDataPath build test`. The xcodeproj is generated, never committed.
- Screenshots without launching: `TEST_RUNNER_SHOT=<folder> TEST_RUNNER_CATALOG=$PWD/../ledger/discoveries.json TEST_RUNNER_LEDGER=$PWD/../ledger/ledger.json` on the same test command renders every screen at several window sizes.
- `Tests/ClickTests.swift` presses the real buttons in an off-screen window, so it needs no Accessibility permission. Make a pressable row with `.press`, not `.onTapGesture`: on the Mac a tap gesture can't be pressed by VoiceOver.
- "Fieldbook" lists the 92 fields and their questions from `../ledger/fields.json` (bundled, not refreshed).
- A new discovery is a new row in `../ledger/discoveries.json`; its `level` uses the ledger's words. Checks run on launch and every half hour while the app is open (Joshua asked for this on 2026-12-13).
- "Explain it simply" asks `ergot.jaybulb.com/api/plain` (`worker.js`) and runs only when someone presses it. Readers of 14 and under get the text in `ledger/simple.json` at once.
- The splash objects come from `scripts/splash-art.py`.
- OEIS search and entry pages (`Sequences.swift`) use its `fmt=json` search; no match comes back as `null`. Live check: `TEST_RUNNER_LIVEOEIS=1`.
- `Lab.swift` holds the "Try it" screens. The gene numbers are the site's own `biology/landing/results.json` and `study.json`; the proofs are read out of `landing/proofs/index.html` into `ledger.json` by `scripts/ledger-json.py`, so edit the page, not the app.
- OEIS has no API for comments or profiles: `OEIS.swift` and `mcp/ergot_mcp.py` read its public history page, which is not in date order. "Needs a reply" means still in review and an editor spoke last. Sign-in is a web sheet limited to oeis.org and github.com.
- Releases so far are ad-hoc signed, not notarized: importing the Developer ID asks for approval at the iMac.
- Real iPhone: `IPHONE-CHECKLIST.md` is the test list to run on a phone. Results go in the issue.
- iPhone pictures: the simulators on the iMac are broken, so `gh workflow run app.yml` walks the app on a GitHub Mac (`UITests/Tour.swift`) and uploads `ios-shots`. The dark shot still comes out light: setting the appearance from the test did not take.
