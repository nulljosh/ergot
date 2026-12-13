# Ergot for Mac

SwiftUI, macOS 13+ and iOS 17+, xcodegen. The app lists the lab's discoveries from `../ledger/discoveries.json` (bundled, and refreshed from GitHub on launch) and checks each report live: OEIS edits read in review or accepted, ClinicalTrials.gov cells read still wrong or fixed. It only reads; sending a report stays a manual step.

- Build and test: `xcodegen generate && xcodebuild -project Ergot.xcodeproj -scheme Ergot -derivedDataPath build test`. The xcodeproj is generated, never committed.
- Screenshots without launching: `TEST_RUNNER_SHOT=<folder> TEST_RUNNER_CATALOG=$PWD/../ledger/discoveries.json TEST_RUNNER_LEDGER=$PWD/../ledger/ledger.json` on the same test command renders every screen at several window sizes.
- A new discovery is a new row in `../ledger/discoveries.json`; its `level` uses the ledger's words. Checks run on launch and every half hour while the app is open (Joshua asked for this on 2026-12-13).
- "Explain it simply" asks `ergot.jaybulb.com/api/plain` (`worker.js`) and runs only when someone presses it.
- The splash objects come from `scripts/splash-art.py`.
- OEIS has no API: `OEIS.swift` and `mcp/ergot_mcp.py` read its public history page, which is not in date order. "Needs a reply" means still in review and an editor spoke last. Sign-in is a web sheet limited to oeis.org and github.com.
- 2.1 releases are ad-hoc signed, not notarized: importing the Developer ID asks for approval at the iMac.
