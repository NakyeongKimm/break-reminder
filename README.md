# Break Reminder

A lightweight macOS eye-break reminder. Every 45 minutes it blurs your screen and counts down 45 seconds so you can rest your eyes. Lives quietly in your menu bar.

## Features

- **Menu bar icon** — shows `👀 Xm` counting down to the next break; click to open menu
- **Fullscreen blur overlay** — live screenshot with Gaussian blur + darkening
- **Animated ring countdown** — 45-second visual timer on the overlay
- **Skip button** — dismiss the overlay early if needed
- **Adjustable interval** — click `👀` → *Set Interval…* to change how often breaks trigger (persisted across restarts)
- **macOS notification** at the start of each break
- **Handles sleep/wake** — uses wall-clock time, not a raw sleep timer
- **Auto-starts at login** via launchd

## Requirements

- macOS (with Xcode Command Line Tools for Swift compiler)
- Python 3 with `Pillow` (installed automatically by `install.sh`)

## Repository structure

```
break-reminder/
├── src/
│   ├── menubar.swift       # Swift menu bar app (compiled binary gitignored)
│   └── break_reminder.py   # Python fullscreen overlay
├── scripts/
│   ├── install.sh          # Installs deps, compiles, registers launchd agent
│   └── uninstall.sh        # Removes launchd agent and kills processes
├── requirements.txt
├── README.md
└── LICENSE
```

## Setup

```bash
cd break-reminder
./scripts/install.sh
```

This installs Python dependencies, compiles the native menu bar binary, creates a launchd entry, and starts the reminder immediately. It will auto-run on every login.

**Run manually (no auto-start):**

```bash
pip3 install -r requirements.txt
swiftc src/menubar.swift -o src/menubar
PYTHON_PATH=$(which python3) SCRIPT_PATH=$PWD/src/break_reminder.py ./src/menubar
```

## Menu bar

| Action | What it does |
|---|---|
| Click `👀 Xm` | Open menu |
| Set Interval… | Change how often breaks trigger |
| Take Break Now | Trigger the overlay immediately |
| Skip Next Break | Reset the timer without a break |
| Quit | Stop the reminder |

## Uninstall

```bash
./scripts/uninstall.sh
```

## Permissions

The first time the break overlay appears, macOS may prompt for **Screen Recording** permission — needed for the blur effect. Grant it in:

> System Settings → Privacy & Security → Screen Recording

Without it the overlay still works but shows a solid dark screen instead of blurred.

## Logs

```
~/.break_reminder.log
```

## Customization

To change the break duration, edit `break_reminder.py`:

```python
BREAK_DURATION = 45  # overlay duration in seconds
```

The work interval can be changed at runtime via *Set Interval…* in the menu bar, or by editing `~/.break_reminder_interval` (plain number in minutes).
