---
description: Regenerate .xcodeproj from project.yml then build both targets
---

Full regenerate-and-build cycle. Use this after changing `project.yml` or when the build seems stale.

Steps:
1. Regenerate the Xcode project: `xcodegen generate`
2. Build the main app: `xcodebuild -scheme NotchUtils -sdk macosx -destination 'platform=macOS' build 2>&1`
3. Build the hook helper CLI: `xcodebuild -scheme NotchAgentHookHelper -sdk macosx -destination 'platform=macOS' build 2>&1`
4. For each step, filter output to lines with `error:`, `warning:`, `BUILD SUCCEEDED`, or `BUILD FAILED`.
5. Report a summary: which steps passed/failed, and any errors with file:line references.
