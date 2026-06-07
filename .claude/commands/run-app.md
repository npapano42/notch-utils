---
description: Build NotchUtils and relaunch it, killing any existing instance first
---

Build the NotchUtils app and relaunch it so the latest code is running.

Steps:
1. Kill any running instance: `pkill -x NotchUtils; sleep 0.5` (ignore failure if not running)
2. Build: `xcodebuild -scheme NotchUtils -sdk macosx -destination 'platform=macOS' build 2>&1`
3. If the build failed, show error lines and stop — do not launch.
4. Find the built .app path. It will appear in the build output after `SYMROOT=` or in a line like `Build products dir: ...`. The typical path is: `~/Library/Developer/Xcode/DerivedData/NotchUtils-*/Build/Products/Debug/NotchUtils.app` — use `find ~/Library/Developer/Xcode/DerivedData -name "NotchUtils.app" -maxdepth 6 2>/dev/null | head -1` to locate it.
5. Launch the app: `open <found-path>`
6. Report: build result, app path, and whether launch succeeded.
