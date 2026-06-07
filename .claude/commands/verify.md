---
description: Two-part verification: run tests (if any), then E2E smoke test clicking the notch
---

Verify NotchUtils in two parts. Always run both parts and report a combined pass/fail at the end.

---

## Part 1 — Tests

Check whether a test target exists in the project:
```
grep -i "test" /Users/nicholaspapano/Code/notch-utils/project.yml
```

**If a test target exists**, run it:
```
xcodebuild test -scheme NotchUtils -sdk macosx -destination 'platform=macOS' 2>&1 | grep -E "(error:|Test Case|passed|failed|BUILD)"
```
Record: passed, failed, or error.

**If no test target exists**, record "No tests configured" and continue to Part 2.

---

## Part 2 — E2E Smoke Test

### Setup

**Ensure cliclick is installed** (needed to simulate mouse clicks):
```
which cliclick || brew install cliclick
```

**Kill any existing NotchUtils instance, build, and relaunch:**
```
pkill -x NotchUtils; sleep 0.3
xcodebuild -scheme NotchUtils -sdk macosx -destination 'platform=macOS' build 2>&1 | grep -E "(error:|BUILD)"
```
If the build failed, stop and report failure. Otherwise find and launch the app:
```
find ~/Library/Developer/Xcode/DerivedData -name "NotchUtils.app" -maxdepth 7 2>/dev/null | head -1
open <found-path>
sleep 1.5
```

**Get the notch screen geometry** using Swift (gives logical-point coordinates that cliclick uses):
```
swift -e 'import AppKit; let s = NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.main!; let f = s.frame; print("screenWidth=\(Int(f.width)) screenHeight=\(Int(f.height)) notchInset=\(Int(s.safeAreaInsets.top))")'
```
Compute:
- `notchCenterX` = screenWidth / 2
- `notchClickY` = 10  (near top of screen; cliclick uses y=0 at top-left)

### Smoke test steps

**Step 1 — Baseline screenshot (collapsed state):**
```
screencapture -x /tmp/notch-verify-1-collapsed.png
```
Read the screenshot and confirm the notch appears as a small dark pill at the top center of the screen.

**Step 2 — Click the notch to expand:**
```
cliclick c:<notchCenterX>,<notchClickY>
sleep 0.6
screencapture -x /tmp/notch-verify-2-expanded.png
```
Read the screenshot. Confirm the notch has visibly expanded downward into a panel.

**Step 3 — Click outside to collapse:**
Click 200px to the left of notch center, well outside the panel:
```
cliclick c:<notchCenterX - 300>,<notchClickY>
sleep 0.5
screencapture -x /tmp/notch-verify-3-collapsed-again.png
```
Read the screenshot. Confirm the notch has returned to its collapsed pill shape.

**Step 4 — Click to expand again, then click inside the expanded panel** (verifies that clicks inside the panel work without collapsing it — this is the bug we fixed):
```
cliclick c:<notchCenterX>,<notchClickY>
sleep 0.6
cliclick c:<notchCenterX>,<notchClickY + 100>
sleep 0.3
screencapture -x /tmp/notch-verify-4-still-expanded.png
```
Read the screenshot. Confirm the panel is **still expanded** (click inside should not have collapsed it).

---

## Report

Output a clear summary table:

| Check | Result |
|---|---|
| Tests | passed / failed / not configured |
| App builds | pass / fail |
| Collapses on start | pass / fail |
| Expands on notch click | pass / fail |
| Collapses on outside click | pass / fail |
| Stays expanded on inside click | pass / fail |

Overall: **PASS** (all rows pass) or **FAIL** (any row fails, with details).
