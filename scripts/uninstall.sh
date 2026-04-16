#!/bin/bash
PLIST="$HOME/Library/LaunchAgents/com.user.breakreminder.plist"
if [ -f "$PLIST" ]; then
    launchctl unload "$PLIST" && rm "$PLIST"
    echo "Break reminder uninstalled."
else
    echo "Not installed via launchd."
fi
pkill -x menubar 2>/dev/null && echo "Killed menu bar process." || true
pkill -f break_reminder.py 2>/dev/null && echo "Killed overlay process." || true
