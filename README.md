# watchdog-kit

Small watchdogs for an [Omarchy](https://omarchy.org) laptop: scripts that notice a recurring system problem
(a suspend/wake loop, a flaky Bluetooth controller), save a report, optionally fix it, and send a desktop
notification. Clicking the notification opens your default coding agent on the report to find the cause.

The kit is the shared part plus a Claude Code skill that builds new watchdogs in the same style. The
watchdogs themselves are machine-specific and live on the machine, not in this repo.

## What's in it

| Path | What |
|---|---|
| `bin/watchdog-notify` | Notification from root or the user; the click opens `watchdog-investigate` on the report |
| `bin/watchdog-investigate` | Opens the default agent (`omarchy-agent`) with a prompt built from the watchdog's header and report |
| `bin/watchdogs` | Lists installed watchdogs: what each does, its cost, when it last fired |
| `skills/watchdog/` | The `/watchdog` skill: new, change, remove, list |

## Install

```sh
git clone git@github.com:mibbo/watchdog-kit.git ~/sync/git/watchdog-kit
~/sync/git/watchdog-kit/scripts/install
```

This links the skill to `~/.claude/skills/watchdog` and copies `bin/` to `/usr/local/bin` (sudo). The tools are
copied rather than linked because watchdogs run them as root. Run `scripts/install` again after a `git pull`.
`scripts/uninstall` removes both.

## Use

In Claude Code, type `/watchdog` and describe the problem, e.g. `/watchdog new the wifi drops after resume`.
The skill is user-invoked only (`disable-model-invocation`), so it adds nothing to other sessions.

For each new watchdog the skill finds the signal on your machine, checks whether a direct fix would be better,
and shows a design with a **cost card** (CPU, battery, delay added to suspend or resume, disk, misfire risk)
and a verdict on whether it's worth it. Only then does it build, test with dry runs, and give you one install
command.

A watchdog is any `/usr/local/bin/<name>-watchdog` script with a header like:

```sh
# watchdog: What goes wrong, how it is noticed, what it does about it.
# watchdog-cost: ~20 ms CPU a minute while awake; idle in suspend; reports only on a fault.
```

and reports in `/var/log/<name>-watchdog/<event>-<date>/summary.txt`. One that keeps them elsewhere, such as a
watchdog that runs as the user, says where in a `# watchdog-reports:` line. See
[`skills/watchdog/conventions.md`](skills/watchdog/conventions.md).

## Requirements

Omarchy (for `omarchy-notification-send` and `omarchy-agent`) with a default agent set
(`omarchy default agent claude`). Without one, clicking a notification opens the report's summary instead.

## License

MIT
