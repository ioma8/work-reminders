#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE_APP="$ROOT_DIR/dist/WorkReminders.app"
TARGET_APP="/Applications/WorkReminders.app"

"$ROOT_DIR/scripts/build_app.sh" debug

osascript -e 'tell application id "cz.kolcar.work-reminders" to quit' >/dev/null 2>&1 || true
sleep 1

rm -rf "$TARGET_APP"
ditto "$SOURCE_APP" "$TARGET_APP"
codesign --force --deep --sign - "$TARGET_APP" >/dev/null

open "$TARGET_APP"
echo "Installed and launched $TARGET_APP"
