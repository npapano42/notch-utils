---
description: Build the NotchUtils app and report errors
---

Build the NotchUtils macOS app with xcodebuild.

Steps:
1. Run: `xcodebuild -scheme NotchUtils -sdk macosx -destination 'platform=macOS' build 2>&1`
2. Filter output to lines containing `error:`, `warning:`, `BUILD SUCCEEDED`, or `BUILD FAILED`
3. Report whether the build succeeded or failed. If it failed, show the full error lines with file paths and line numbers so the user can navigate to them.
