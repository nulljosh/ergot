# Ergot on a real iPhone: test checklist

Until now the iPhone app has only run in the simulator. Use this list on a real phone and write down what you see.

## Before you start

- A Mac with Xcode, and an iPhone running iOS 17 or later.
- Connect the iPhone with a cable. Tap Trust on the phone if asked.
- On the phone, turn on Developer Mode (Settings > Privacy & Security > Developer Mode) and restart it.
- In Xcode, sign in with the Apple ID for the signing team. Then choose that team for the ErgotiOS target. Do not commit this choice. The signing settings in the repo belong to the owner.
- Make the project: `cd macos && xcodegen generate`, then open `Ergot.xcodeproj`.
- Pick the ErgotiOS scheme and your iPhone as the target. Press Run.

Write down before you test:

- iPhone model: ______
- iOS version (Settings > General > About): ______
- Date: ______

## 1. Install and open

- [ ] The app installs without an error.
- [ ] The app opens and does not crash.
- [ ] The welcome screens show. You can get through them.
- [ ] Force-quit the app and open it again. It opens normally.

## 2. Reading the lab's findings

- [ ] The list of discoveries loads.
- [ ] Opening a discovery shows its title, its level and its sources.
- [ ] Each source link opens the right page.
- [ ] The copy button on an identifier (A-number, NCT, PMID, DOI) copies it. Paste it somewhere to check.
- [ ] Fields: the list shows 92 fields. Opening one shows its question.
- [ ] Search finds a known number, such as A386859. A made-up search shows no result and does not crash.

## 3. Explain it simply

- [ ] The button asks for a plain explanation only when pressed.
- [ ] With Wi-Fi on, the explanation appears.
- [ ] In Airplane Mode, the app says it cannot reach the network and does not crash.
- [ ] Set your age to 14 or under (if the app asks). The text in the bundled file shows at once.

## 4. Try it screens

- [ ] Every "Try it" screen opens.
- [ ] Every button can be pressed. Buttons are easy to hit with a thumb.

## 5. Text size and display

- [ ] Settings > Display & Brightness > Text Size: set the largest size. Text grows, and nothing is cut off or overlaps.
- [ ] Settings > Accessibility > Display & Text Size > Bold Text: turn it on. The app still reads well.
- [ ] Switch between Light and Dark appearance. Text stays readable.
- [ ] Turn the phone sideways. The app stays in portrait and does not jump or break.

## 6. VoiceOver

Turn on VoiceOver (Settings > Accessibility > VoiceOver, or triple-click the side button).

- [ ] The welcome screen reads in a sensible order.
- [ ] Every button says what it does.
- [ ] A list row can be opened with a double tap.
- [ ] Nothing is read twice or left out.

## 7. Offline and returning

- [ ] With Airplane Mode on, the app still opens and shows the bundled discoveries.
- [ ] Put the app in the background for a few minutes, then bring it back. It picks up where it was.
- [ ] Leave the app open for at least 30 minutes with Wi-Fi on. The checks for updates still run, and nothing crashes.

## Results

For each item, write "pass" or "fail". For each fail, write what you did, what you expected and what happened. Add a screenshot if you can.

Send the filled-in list in the issue or the pull request. Do not change the app's name, icon or signing without the owner.
