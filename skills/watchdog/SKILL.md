---
name: watchdog
description: Build, change, remove or list watchdogs, the small scripts that notice a recurring system problem, save a report, act on it and send a notification that opens an AI investigation on click.
argument-hint: "[new|change|remove|list] <problem or watchdog name>"
disable-model-invocation: true
---

# Watchdogs

A **watchdog** is a script in `/usr/local/bin/<name>-watchdog` that notices one recurring problem on this
machine, saves a report, optionally acts on it, and notifies the desktop. Clicking the notification opens the
default coding agent on the report. The shared tools come from watchdog-kit (this skill's repo):
`watchdog-notify` (notification + click), `watchdog-investigate` (opens the agent), `watchdogs` (list).

If `/usr/local/bin/watchdog-notify` is missing, ask the user to run `<kit>/scripts/install` first (`<kit>` is
two folders up from this file, resolved through the symlink).

Existing watchdogs are the best examples: `watchdogs` lists them. `sleep-watchdog` is a sleep hook,
`bluetooth-watchdog` is a timer.

## New watchdog

1. **Find the signal.** Pin down what goes wrong, and find the evidence on this machine yourself: the exact
   log line, sysfs value, counter or event, and when it happened. Done when you can name the signal, a
   threshold that separates the problem from normal noise, and you have seen it (or its normal value) here.
2. **Worth-it check.** If a direct fix exists (a config setting, a kernel parameter, an existing tool,
   replacing a part), say so and offer it instead or alongside. A watchdog is for problems that can't be
   fixed yet, or that need catching while the real fix is found.
3. **Design.** Pick the trigger with [triggers.md](triggers.md), the action (fix, or report only), the
   cooldown, and what the report captures. Estimate the cost card with [cost.md](cost.md). Show the user the
   design and the cost card in a few lines, including the verdict on whether it's worth it, and wait for go.
4. **Build** from [templates/watchdog.sh](templates/watchdog.sh), following [conventions.md](conventions.md).
   Stage every file in the scratchpad.
5. **Test** with dry runs and faked inputs (`WD_LOG`, `WD_STATE`, `WD_DRY_RUN`, `WD_FAKE_*`). Every branch
   gets a case: fires, each guard that should stop it, cooldown, `status`, `test`. Done when each case's
   output has been shown and matches what it should do.
6. **Install.** Give the user one `! sudo install ...` command (plus `systemctl enable --now` or
   `udevadm control --reload` as the trigger needs). Then check the installed files match the staged ones,
   and have the user run `sudo <name> test` and click the notification.
7. **Measure** the real cost (cost.md) and write it on the `# watchdog-cost:` line; reinstall if it changed.
8. **Log** it with the tweaks skill: one entry per watchdog, Source `custom`, Related: watchdog-kit.
9. **Report**: what it watches, what it does, the measured cost card, how to test it.

## Change a watchdog

Read the script and its units first. Make the change in a scratchpad copy, then run steps 5 to 8 against it.
When the change could alter existing behaviour, also run the same inputs through the installed version and
compare the outputs.

## Remove a watchdog

Disable and remove its trigger (timer, service, hook or rule), its script, and `/var/lib/<name>` (ask before
deleting reports in `/var/log/<name>`, or where its `# watchdog-reports:` line says), using the tweaks entry's **Undo**. Then move the tweaks entry to
Removed. The kit stays installed.

## List

Run `watchdogs` and show its output as a short table: name, what it does, cost, last fired.
