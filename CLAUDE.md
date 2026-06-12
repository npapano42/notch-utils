# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What This Is

**NotchUtils** — a macOS notch app (Swift + SwiftUI + AppKit) that turns the MacBook notch into a productivity surface. Similar to [macnotch.io](https://macnotch.io) but with extra features, primarily Claude AI agent status/usage tracking. Personal use, **no App Sandbox**.

Milestones:
1. ✅ Notch shell + Claude AI-agent module
2. ✅ Dashboard, Calendar (EventKit), Notes (local)
3. ✅ Live activities — media, battery, Bluetooth, downloads, timers, weather
4. Drop actions — image conversion (HEIC↔PNG↔JPG)

## Build & Run

```bash
# Prerequisites (first time only)
brew install xcodegen

# Generate .xcodeproj (run after any project.yml change)
xcodegen generate

# Build the main app
xcodebuild -scheme NotchUtils -sdk macosx -destination 'platform=macOS' build

# Build the Claude hook helper CLI
xcodebuild -scheme NotchAgentHookHelper -sdk macosx -destination 'platform=macOS' build

# Open in Xcode
open NotchUtils.xcodeproj
```

The `.xcodeproj` is git-ignored — always regenerate from `project.yml`. To add a new source file, just create it; XcodeGen picks up all `.swift` files in the `NotchUtils/` tree (excluding `Resources/hooks/`).

## Architecture

### Entry point
`NotchUtilsApp.swift` — SwiftUI `@main`, attaches `AppDelegate` via `NSApplicationDelegateAdaptor`. No Dock icon (`LSUIElement = true`). Settings window is the only Scene.

### Notch window
- `NotchWindowController` — builds the `NotchPanel` and positions it. Owns a global mouse monitor to collapse on outside click.
- `NotchPanel` (NSPanel subclass) — borderless, floats above menu bar (`statusBar` level + 2), `canJoinAllSpaces`.
- `NotchGeometry` — derives the correct frame from `NSScreen.safeAreaInsets`/`auxiliaryTopLeftArea`; falls back to a centred capsule on non-notch screens.

### State machine
`NotchViewModel` (`@MainActor ObservableObject`) — three states: `.collapsed`, `.peeking`, `.expanded(moduleID)`. Spring-animated transitions. Holds the module list and the `LiveActivityQueue`.

### Module system
`NotchModule` protocol (`@MainActor`) — `id`, `title`, `icon`, `makeExpandedView() -> AnyView`, optional `liveActivityProvider`. Add a new module by conforming to the protocol and appending it to `NotchWindowController.setupModules()`.

### Views
- `NotchRootView` — routes to `CollapsedView` / `PeekingView` / `ExpandedView` based on state. Handles notch vs capsule layout.
- `ExpandedView` — hosts the active module view + tab bar (if >1 modules) + collapse handle.

### Services
- `FileWatcher` — FSEvents wrapper; used by agent log watcher and drop intake (M4).
- `KeychainReader` — reads Claude OAuth creds from macOS Keychain (`service: "Claude Code-credentials"`).
- `AppSupport` — enum with helpers for `~/Library/Application Support/NotchUtils/`; centralises path construction so modules don't inline `NSHomeDirectory()` calls.
- `LiveActivityCenter` — `@MainActor ObservableObject` that owns all M3 live-activity data sources (`DownloadsWatcher`, `BatteryMonitor`, `TimerStore`, `BluetoothMonitor`, `MediaMonitor`, `WeatherMonitor`) and their providers. Injected into the SwiftUI environment so collapsed accessories can read live state. Decoupled from `NotchModule` (these features have no expanded tab).

### AI Agent module (`Modules/AIAgent/`)
The core differentiating feature. Files:
| File | Purpose |
|---|---|
| `AIAgentModule.swift` | `NotchModule` conformance; wires monitor + activity provider |
| `ClaudeAgentMonitor.swift` | `@MainActor` ObservableObject; merges hook events + JSONL log entries into `[AgentSession]` |
| `SessionLogWatcher.swift` | FSEvents watch on `~/.claude/projects/**/*.jsonl`; parses token usage |
| `UsageMonitor.swift` | Sums tokens across 5-hour and weekly windows from JSONL |
| `ClaudeHookInstaller.swift` | Idempotently merges Stop/Notification hooks into `~/.claude/settings.json` |
| `AIAgentLiveActivity.swift` | Watches `ClaudeAgentMonitor.$sessions` and pushes peek notifications to `LiveActivityQueue` |
| `AIAgentView.swift` | Expanded UI: session list with status dots + usage gauges |
| `AgentSession.swift` | Data models: `AgentSession`, `AgentStatus`, `HookEvent` |

**Data flow:**
1. Claude Code hook fires → `notch-agent-hook` binary writes JSON to `~/Library/Application Support/NotchUtils/agent-events/`
2. `ClaudeAgentMonitor` FSEvents-watches that dir → `applyHookEvent()` updates session status
3. `SessionLogWatcher` FSEvents-watches `~/.claude/projects/**/*.jsonl` → parses token usage
4. `UsageMonitor` sums tokens for 5h/weekly windows
5. `AIAgentLiveActivityProvider` watches `$sessions` publisher → pushes `LiveActivity` peek events

### Calendar module (`Modules/Calendar/`)
| File | Purpose |
|---|---|
| `CalendarModule.swift` | `NotchModule` conformance; wires `CalendarStore` + live activity provider |
| `CalendarStore.swift` | EventKit wrapper; fetches upcoming events, requests access |
| `CalendarEventSummary.swift` | Data model for a displayable event |
| `CalendarView.swift` | Expanded UI: scrollable event list grouped by day |
| `CalendarLiveActivityProvider.swift` | Peeks a pre-meeting alert before events start |

### Dashboard module (`Modules/Dashboard/`)
Home tab. Holds references to sibling stores; owns no data source of its own. Shows glanceable summaries from every other module (`ClaudeAgentMonitor`, `CalendarStore`, battery/timer state).

### Notes module (`Modules/Notes/`)
Quick-note scratchpad. `NotesStore` persists to a local JSON file in `AppSupport`. No permissions required.

### Live Activities subsystem (`LiveActivities/`)
These providers have no expanded module tab — they only push peek notifications to `LiveActivityQueue` and optionally display collapsed accessories. All owned by `LiveActivityCenter`.

| Subfolder | Monitor | What it watches |
|---|---|---|
| `Battery/` | `BatteryMonitor` | Charging transitions, low-battery thresholds |
| `Bluetooth/` | `BluetoothMonitor` | Device connect/disconnect (IOBluetooth) |
| `Downloads/` | `DownloadsWatcher` | New files in `~/Downloads` |
| `Media/` | `MediaMonitor` | Track changes via MediaRemote |
| `Timers/` | `TimerStore` | Countdown timer completions |
| `Weather/` | `WeatherMonitor` | Morning conditions refresh (WeatherKit) |

Battery and Media also ship `*CollapsedAccessory` views displayed in `CollapsedView`.

### Tests (`NotchUtilsTests/`)
12 test files covering: `AgentSession`, `BatteryLogic`, `CalendarSummary`, `ClaudeAgentMonitor`, `DownloadsFilter`, `LiveActivityQueue`, `NotchViewModel`, `NotesStore`, `SessionLogWatcher`, `TimerStore`, `UsageMonitor`, `WeatherFormatting`.

### Hook helper
`NotchUtils/Resources/hooks/main.swift` — tiny CLI (`notch-agent-hook`) invoked by Claude Code hooks. Reads `CLAUDE_SESSION_ID`, `CLAUDE_CWD`, `CLAUDE_MODEL` env vars; writes a JSON event file. Built as the `NotchAgentHookHelper` Xcode target.

## Skills

Project skills live in `.claude/commands/`. Current skills: `build`, `rebuild`, `run-app`, `verify`.

**If you use a skill and it doesn't do what it should, update it before moving on.** Don't work around a broken skill — fix the skill so the next use works without debugging. For example, the `verify` skill initially didn't explain how to handle a full-width transparent panel (clicks go to our app even when `hitTest` returns nil, so the global mouse monitor never fires for side-of-notch clicks). That kind of app-specific context belongs in the skill so future runs don't repeat the same investigation.

What "update it" means in practice:
- Add the correct build/launch commands if they were wrong or missing
- Document platform-specific gotchas discovered during the run (e.g. cliclick coordinate system, `panelFrame` vs active content bounds)
- Tighten the verification steps so the skill exercises the actual surface, not just a happy path
- If a skill needed external tools (`cliclick`, etc.), note the `brew install` in the skill

## Key Conventions

- All UI and module code must be `@MainActor`-isolated. Protocol requirements in `NotchModule` and `LiveActivityProviding` are `@MainActor`.
- `SessionLogWatcher` and `FileWatcher` are `@unchecked Sendable` — they dispatch all callbacks to the main actor via `Task { @MainActor in ... }`.
- `SWIFT_STRICT_CONCURRENCY = targeted` (not `complete`) — allows the FSEvents callback pattern without fighting Swift 6 sending rules.
- No App Sandbox entitlement — required for reading `~/.claude`, accessing Keychain creds, installing hooks.
- `project.yml` is the source of truth. Never edit `.xcodeproj` directly.
