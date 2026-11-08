# Triggers

Pick by how the signal appears. The cost profile is the main difference.

| Signal | Trigger | Cost profile | Example |
|---|---|---|---|
| A state you can read any time (a counter, a log count over the last minutes, a sysfs value) | systemd timer | One short run per interval while awake; nothing in suspend | `bluetooth-watchdog` |
| A log line the moment it appears | Service following the journal | One idle process (a few MB RAM), wakes only when matching lines arrive | Omarchy's `omarchy-crash-watch` |
| Something around suspend and resume | Sleep hook | Adds its run time to every suspend and resume; nothing in between | `sleep-watchdog` |
| A device appearing, disappearing or changing | udev rule | Nothing until the event | — |

Prefer the event-driven triggers (journal, sleep hook, udev) when the signal is an event; use a timer when
it's a state. Pick the longest timer interval that still catches the problem in time.

## Timer

```ini
# /etc/systemd/system/<name>-watchdog.service
[Unit]
Description=<What it recovers or reports>
ConditionPathExists=<a path the watchdog needs, e.g. the device>

[Service]
Type=oneshot
ExecStart=/usr/local/bin/<name>-watchdog check
StateDirectory=<name>-watchdog
LogsDirectory=<name>-watchdog
```

```ini
# /etc/systemd/system/<name>-watchdog.timer
[Unit]
Description=Check <thing> for <problem>

[Timer]
OnBootSec=2min
OnUnitActiveSec=1min
AccuracySec=10s
Unit=<name>-watchdog.service

[Install]
WantedBy=timers.target
```

Leave out `WakeSystem=`: a watchdog must never wake the laptop from sleep. Enable with
`sudo systemctl enable --now <name>-watchdog.timer`.

## Journal follower

The service runs a loop instead of `check`; give the script a `watch` command:

```bash
watch() {
  # -n 0: don't re-handle old lines after a restart
  journalctl -f -n 0 -o cat -k --grep 'SOME ERROR' | while IFS= read -r line; do
    check   # or count matches in a window here, then check
  done
}
```

```ini
[Service]
Type=simple
ExecStart=/usr/local/bin/<name>-watchdog watch
Restart=always
RestartSec=5
StateDirectory=<name>-watchdog
LogsDirectory=<name>-watchdog

[Install]
WantedBy=multi-user.target
```

For problems in the user's own session (their apps, their journal), make it a user service in
`~/.config/systemd/user/` instead; `watchdog-notify` then sends directly.

## Sleep hook

```sh
#!/bin/sh
# /usr/lib/systemd/system-sleep/<name>-watchdog: called with pre|post <action>
exec /usr/local/bin/<name>-watchdog "$@"
```

The script handles `pre` and `post` (the action is in `$SYSTEMD_SLEEP_ACTION` or `$2`). Everything here
delays suspend or resume, so keep it to reading values; start reports and actions with
`systemd-run --no-block --quiet /usr/local/bin/<name>-watchdog trigger ...`. Always exit 0.

## udev rule

```
# /etc/udev/rules.d/90-<name>-watchdog.rules
ACTION=="remove", SUBSYSTEM=="usb", ATTR{idVendor}=="xxxx", RUN+="/usr/bin/systemd-run --no-block --quiet /usr/local/bin/<name>-watchdog check"
```

udev kills slow `RUN` programs, so always go through `systemd-run`. Reload with
`sudo udevadm control --reload`.
