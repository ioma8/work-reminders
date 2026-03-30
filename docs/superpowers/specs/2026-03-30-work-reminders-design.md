# Work Reminders Design

**Goal:** Build a simple, reliable macOS menu bar app that fetches a remote iCal feed, shows upcoming events for the current week, sends an hourly summary notification, and sends separate reminders 5 minutes and 1 minute before each event.

## Scope

- Native macOS app only
- Menu bar only, no Dock-first workflow
- Upcoming events only
- Current week popup view
- Hourly refresh of the remote iCal feed
- Local notifications for hourly summaries and per-event reminders

## Architecture

The app is a small SwiftUI macOS menu bar application using `MenuBarExtra`. It fetches the remote iCal feed with `URLSession`, parses `VEVENT` entries into a focused internal event model, persists the most recent successful snapshot locally, and schedules local notifications with `UNUserNotificationCenter`.

On launch and every hour after that, the app refreshes the feed and rebuilds notification requests from the latest snapshot. The menu bar popup lists only upcoming events whose start date is within the current calendar week.

## Components

### App Shell

- SwiftUI app entry point
- `MenuBarExtra` for the menu bar UI
- Startup wiring for refresh loop and notification permission

### Calendar Fetcher

- Downloads the `.ics` file from the configured URL
- Uses `URLSession`
- Surfaces fetch failures without clearing prior valid data

### ICS Parser

- Parses a limited subset of iCalendar sufficient for this feed
- Supports `UID`, `SUMMARY`, `DTSTART`, `DTEND`
- Produces a stable identifier per event for notification deduplication

### Event Store

- Holds the latest successful list of events in memory
- Persists the last successful snapshot to disk
- Restores snapshot on startup before the next network refresh

### Reminder Scheduler

- Requests notification authorization
- Replaces this app's pending notification requests on refresh
- Schedules:
  - top-of-hour summary notifications
  - event reminders at 5 minutes before start
  - event reminders at 1 minute before start
- Ignores reminders already in the past

### Menu Bar View Model

- Exposes upcoming current-week events
- Exposes last refresh time and error state
- Supports manual refresh from the menu

## Behavior

### Hourly Summary

At the top of each hour, the app shows one notification containing all upcoming events from now forward for the rest of the current week. If no upcoming events remain, no summary notification is scheduled for that hour.

### Event Reminders

Each event can produce two direct reminders:

- 5 minutes before the start time
- 1 minute before the start time

Past reminder times are skipped.

### Reliability Rules

- Keep the last successful event snapshot if the network request fails
- Reschedule notifications from fresh data on each successful refresh
- Restore persisted snapshot on app launch
- Show fetch status in the menu UI

## Data Model

Each event contains:

- `id`
- `title`
- `startDate`
- `endDate`

Derived helper logic computes:

- upcoming events
- current-week upcoming events
- reminder trigger times

## Testing

Minimal automated coverage should verify:

- iCal parsing for basic `VEVENT` fields
- filtering to upcoming events in the current week
- reminder generation for 5-minute and 1-minute notifications
- hourly summary grouping logic

## Constraints

- Keep implementation small and dependency-light
- Prefer standard Apple frameworks over third-party libraries
- Reliability over feature breadth
