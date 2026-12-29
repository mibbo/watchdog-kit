# Watchdog conventions

Every watchdog follows these, so `watchdog-investigate` and `watchdogs` work without per-watchdog setup.

## Files

| What | Where |
|---|---|
| Script | `/usr/local/bin/<name>-watchdog` |
| Reports | `/var/log/<name>-watchdog/<event>-<date>/` (`LogsDirectory=` in a service), or [elsewhere](#reports-elsewhere) |
| State (cooldown stamp, lock, counters) | `/var/lib/<name>-watchdog/` (`StateDirectory=`); `/run/<name>-watchdog/` for state that must not survive a reboot |
| Trigger | `/etc/systemd/system/<name>-watchdog.{service,timer}`, a sleep hook in `/usr/lib/systemd/system-sleep/`, or a udev rule in `/etc/udev/rules.d/` |

## Header

The first comment lines describe the watchdog. `watchdog-investigate` puts the `# watchdog:` lines in the
agent's prompt, and `watchdogs` shows the first one and the cost line:

```
# watchdog: What goes wrong, how it is noticed, what it does about it.
# watchdog: Extra pointers for an investigation (other logs, how to compare).
# watchdog-cost: ~20 ms CPU a minute while awake; idle in suspend; reports only on a fault.
```

### Reports elsewhere

Use the default folder unless the watchdog runs as the user, who can't write to `/var/log`, or its reports
belong with an app's own data. Then name the folder that holds the report folders in the header:

```
# watchdog-reports: ~/.local/state/<app>/*/reports
```

Write one line. The path starts with `/` or `~/` and may have wildcards. `watchdogs` and
`watchdog-investigate` look there instead of in `/var/log`. Without the line they use the default.

## Commands

- `check` (or the hook/loop entry point): detect once and act. Default when run without arguments.
- `status`: current signal value, last action, newest reports.
- `test`: write a report marked as a test (folder name ends in `-test`) and send the notification, without
  acting. This is how the user checks the click.

## Reports

`summary.txt` first line says what happened in one sentence; then when, the signal value and threshold, and
the action and its result. Next to it go the logs from around the event (`journal.log`, `kernel.log`) and a
`system.txt` snapshot of the state that matters for this problem. Write the report before acting, so a
failing action still leaves evidence. Keep reports world-readable: the investigating agent runs as the user.

## Safety

- **Cooldown**: stamp the time before acting, so a failing or slow action can't retry in a storm.
- **Lock**: `flock -n` in anything a timer runs, so overlapping runs exit.
- **Guards**: check every condition that makes the action wrong (on AC, lid open, device missing, already
  fixed) and exit quietly when one holds.
- **Never break the host**: a sleep hook or udev rule must stay fast and must exit 0. Hand slow work (reports,
  actions) to `systemd-run --no-block`.
- **Testable**: read inputs through functions that honour `WD_FAKE_*` variables, honour `WD_LOG`/`WD_STATE`
  overrides, and `WD_DRY_RUN=1` prints the action instead of doing it. A watchdog adapted from an older one
  may keep its own prefix (`SW_`, `BW_`).
- Log each event with `logger -t <name>-watchdog`.

## Notification

```
watchdog-notify [-u low|normal|critical] [-g glyph] <name>-watchdog "<Title>" "<What happened and what was done>." "$report_dir"
```

It works from root or the user, appends "Click to investigate with AI." and makes the click open the agent on
that report. Use `critical` only when the user should act (the laptop was hibernated, data at risk). Leave out
the report dir for a purely informational notification.
