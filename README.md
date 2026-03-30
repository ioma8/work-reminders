# Work Reminders

Small macOS menu bar app that:

- fetches the Raynet iCal feed every hour
- shows all upcoming events for the current week in the menu bar popup
- sends an hourly notification summary of upcoming events
- sends separate reminders 5 minutes and 1 minute before each event

## Run

```bash
./scripts/run_app.sh
```

That builds `dist/WorkReminders.app` and opens it.

## Build Only

```bash
./scripts/build_app.sh
```

## Notes

- On first launch, macOS will ask for notification permission.
- To keep it always running after login, add `dist/WorkReminders.app` to macOS Login Items.
