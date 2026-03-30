# Work Reminders Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a macOS menu bar app that fetches the Raynet iCal feed hourly, shows upcoming current-week events in the menu, and schedules hourly summary plus 5-minute and 1-minute reminders.

**Architecture:** A native SwiftUI `MenuBarExtra` app coordinates a fetcher, focused iCal parser, persisted event store, and local notification scheduler. The app refreshes on launch and hourly, preserving the last successful snapshot if the network fails.

**Tech Stack:** Swift, SwiftUI, UserNotifications, Foundation, XCTest, Swift Package Manager

---

### Task 1: Scaffold Swift Package and App Entry

**Files:**
- Create: `Package.swift`
- Create: `Sources/WorkRemindersApp/main.swift`

- [ ] **Step 1: Create the package manifest and app entry**
- [ ] **Step 2: Run `swift build` to verify the scaffold compiles**

### Task 2: Add Failing Parser Tests

**Files:**
- Create: `Tests/WorkRemindersTests/ICSParserTests.swift`
- Test: `Tests/WorkRemindersTests/ICSParserTests.swift`

- [ ] **Step 1: Write failing parser tests for `UID`, `SUMMARY`, `DTSTART`, and `DTEND` extraction**
- [ ] **Step 2: Run `swift test --filter ICSParserTests` to verify failure**
- [ ] **Step 3: Implement the minimal parser**
- [ ] **Step 4: Run `swift test --filter ICSParserTests` to verify pass**
- [ ] **Step 5: Run `swift build` to verify overall validity**

### Task 3: Add Failing Schedule Logic Tests

**Files:**
- Create: `Tests/WorkRemindersTests/EventScheduleTests.swift`
- Create: `Sources/WorkRemindersCore/Event.swift`
- Create: `Sources/WorkRemindersCore/EventScheduling.swift`

- [ ] **Step 1: Write failing tests for upcoming-week filtering and reminder times**
- [ ] **Step 2: Run `swift test --filter EventScheduleTests` to verify failure**
- [ ] **Step 3: Implement the minimal event model and schedule logic**
- [ ] **Step 4: Run `swift test --filter EventScheduleTests` to verify pass**
- [ ] **Step 5: Run `swift build` to verify overall validity**

### Task 4: Add Failing Snapshot Persistence Test

**Files:**
- Create: `Tests/WorkRemindersTests/EventStoreTests.swift`
- Create: `Sources/WorkRemindersCore/EventStore.swift`

- [ ] **Step 1: Write failing tests for snapshot save and load**
- [ ] **Step 2: Run `swift test --filter EventStoreTests` to verify failure**
- [ ] **Step 3: Implement the minimal persisted event store**
- [ ] **Step 4: Run `swift test --filter EventStoreTests` to verify pass**
- [ ] **Step 5: Run `swift build` to verify overall validity**

### Task 5: Add Fetcher and Notification Scheduling

**Files:**
- Create: `Sources/WorkRemindersCore/CalendarFetcher.swift`
- Create: `Sources/WorkRemindersApp/NotificationScheduler.swift`
- Create: `Sources/WorkRemindersApp/AppController.swift`

- [ ] **Step 1: Wire fetcher, parser, store, and scheduler through an app controller**
- [ ] **Step 2: Run `swift build` to catch compile issues**
- [ ] **Step 3: Add minimal scheduling logic for hourly summary and per-event reminders**
- [ ] **Step 4: Run `swift build` again**

### Task 6: Add Menu Bar UI

**Files:**
- Create: `Sources/WorkRemindersApp/MenuBarView.swift`

- [ ] **Step 1: Build the menu bar view for current-week upcoming events, status, and manual refresh**
- [ ] **Step 2: Run `swift build` to verify the UI compiles**

### Task 7: Final Verification

**Files:**
- Verify: `Package.swift`
- Verify: `Sources/`
- Verify: `Tests/`

- [ ] **Step 1: Run `swift test`**
- [ ] **Step 2: Run `swift build`**
- [ ] **Step 3: Note any manual macOS notification permission steps for first launch**
