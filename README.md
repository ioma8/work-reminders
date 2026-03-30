# Work Reminders

Small native macOS menu bar app for watching an iCal calendar feed and reminding you about upcoming events.

It:
- fetches the configured iCal feed every 20 minutes
- shows upcoming events for the current week in the menu bar popup
- includes events already in progress
- supports recurring events, `EXDATE`, all-day events, UTC/local/TZID date formats, and event locations
- can show hourly summary notifications
- can show configurable reminders before each event
- can show a separate notification when an event starts
- can suppress notifications during quiet hours or outside workdays
- stores settings per user and applies them immediately after saving

## Setup

On first launch:
- the app opens its Settings window if no iCal URL is configured yet
- enter the iCal feed URL
- choose whether hourly summaries, pre-event reminders, and event-start notifications should be enabled
- choose how many minutes before events reminders should fire
- optionally configure quiet hours, workday-only notifications, and launch at login
- save, and the app starts using the new settings immediately

You can reopen Settings from:
- the gear icon in the popup
- the right-click menu on the menu bar icon

## Settings Storage

User settings are stored per user in standard macOS `UserDefaults`.

That includes:
- iCal feed URL
- whether hourly summary reminders are enabled
- whether pre-event reminders are enabled
- whether event-start notifications are enabled
- the list of reminder offsets in minutes
- quiet-hours settings
- workday-only notification filtering
- launch-at-login preference

Cached event data is stored in the user Application Support directory:
- `~/Library/Application Support/WorkReminders/events.json`

## Settings Features

The Settings window also provides:
- feed validation
- a test notification button
- import/export of settings as JSON
- reset to defaults
- status for last successful refresh, next scheduled refresh, and next pending reminder

## Build

```bash
./scripts/build_app.sh
```

This builds the app bundle into:
- `dist/WorkReminders.app`

## Install And Run

```bash
./scripts/run_app.sh
```

This script:
- builds the app
- installs it to `/Applications/WorkReminders.app`
- ad-hoc signs the installed app
- opens the installed app

## Notes

- On first launch, macOS will ask for notification permission.
- Notifications are more reliable when running the installed `/Applications/WorkReminders.app` copy.
- Launch at login can be enabled directly in the Settings window.
- The release workflow can optionally use Developer ID signing and notarization once Apple credentials are added to GitHub secrets.
