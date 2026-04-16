#!/bin/bash
set -e

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLIST="$HOME/Library/LaunchAgents/com.user.breakreminder.plist"
# Prefer a Python >= 3.9 that isn't the broken Xcode stub
PYTHON=""
for candidate in \
    "$HOME/miniconda/bin/python3" \
    "$HOME/miniconda3/bin/python3" \
    "$HOME/opt/miniconda3/bin/python3" \
    "$(which python3)"; do
    [[ -x "$candidate" ]] || continue
    ver=$("$candidate" -c "import sys; print(sys.version_info >= (3,9))" 2>/dev/null)
    [[ "$ver" == "True" ]] && { PYTHON="$candidate"; break; }
done
[[ -z "$PYTHON" ]] && { echo "Python 3.9+ not found"; exit 1; }

echo "Installing Python dependencies..."
"$PYTHON" -m pip install -r "$REPO_ROOT/requirements.txt" --quiet

echo "Compiling menu bar binary..."
swiftc "$REPO_ROOT/src/menubar.swift" -o "$REPO_ROOT/src/menubar"

echo "Creating launchd plist..."
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.user.breakreminder</string>
  <key>ProgramArguments</key>
  <array>
    <string>$REPO_ROOT/src/menubar</string>
  </array>
  <key>EnvironmentVariables</key>
  <dict>
    <key>PYTHON_PATH</key>
    <string>$PYTHON</string>
    <key>SCRIPT_PATH</key>
    <string>$REPO_ROOT/src/break_reminder.py</string>
  </dict>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>ProcessType</key>
  <string>Interactive</string>
  <key>StandardOutPath</key>
  <string>$HOME/.break_reminder.log</string>
  <key>StandardErrorPath</key>
  <string>$HOME/.break_reminder.log</string>
</dict>
</plist>
EOF

launchctl unload "$PLIST" 2>/dev/null || true
launchctl load "$PLIST"
echo "Done! Break reminder will run automatically at login."
echo "Log: $HOME/.break_reminder.log"
