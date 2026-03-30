# Work Reminders

Small native macOS menu bar app for watching an iCal calendar feed and reminding you about upcoming events.

It:
- fetches the configured iCal feed every hour
- shows upcoming events for the current week in the menu bar popup
- can show hourly summary notifications
- can show configurable reminders before each event
- stores settings per user and applies them immediately after saving

## Setup

On first launch:
- the app opens its Settings window if no iCal URL is configured yet
- enter the iCal feed URL
- choose whether hourly summaries and pre-event reminders should be enabled
- choose how many minutes before events reminders should fire
- save, and the app starts using the new settings immediately

You can reopen Settings from the gear icon in the menu bar popup.

## Settings Storage

User settings are stored per user in standard macOS `UserDefaults`.

That includes:
- iCal feed URL
- whether hourly summary reminders are enabled
- whether pre-event reminders are enabled
- the list of reminder offsets in minutes

Cached event data is stored in the user Application Support directory:
- `~/Library/Application Support/WorkReminders/events.json`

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
- To keep it always running after login, add `/Applications/WorkReminders.app` to macOS Login Items.
