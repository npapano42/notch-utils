---
description: Build NotchUtils and relaunch it, killing any existing instance first
---

Build the NotchUtils app and relaunch it so the latest code is running.

Steps:
1. Kill any running instance: `pkill -x NotchUtils; sleep 0.5` (ignore failure if not running)
2. Build: `xcodebuild -scheme NotchUtils -sdk macosx -destination 'platform=macOS' build 2>&1`
3. If the build failed, show error lines and stop — do not launch.
4. Find the built .app path. It will appear in the build output after `SYMROOT=` or in a line like `Build products dir: ...`. The typical path is: `~/Library/Developer/Xcode/DerivedData/NotchUtils-*/Build/Products/Debug/NotchUtils.app` — use `find ~/Library/Developer/Xcode/DerivedData -name "NotchUtils.app" -maxdepth 6 2>/dev/null | head -1` to locate it.
5. **Re-sign for TCC persistence** (prevents macOS from revoking Downloads/Bluetooth permissions on every rebuild):
   Check if the "NotchUtils Dev" local cert exists:
   ```
   security find-identity -v -p codesigning 2>/dev/null | grep -q "NotchUtils Dev"
   ```
   If it exists, re-sign the app:
   ```
   codesign --force --deep --sign "NotchUtils Dev" <app-path>
   ```
   If it does NOT exist, print this one-time setup note and skip signing:
   > **One-time fix for permission prompts:** macOS TCC (privacy) resets permissions on every build
   > because the app is ad-hoc signed. Create a local cert once to stop this:
   > 1. Open **Keychain Access**
   > 2. Menu → **Certificate Assistant** → **Create a Certificate…**
   > 3. Name: `NotchUtils Dev` | Identity Type: `Self Signed Root` | Certificate Type: `Code Signing`
   > 4. Click Continue through all pages, then Done
   > Re-run `/run-app` after creating the cert — permissions will persist across future builds.
6. Launch the app: `open <found-path>`
7. Report: build result, whether re-signing happened, app path, and whether launch succeeded.
