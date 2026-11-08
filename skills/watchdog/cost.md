# Cost card

Every watchdog gets a cost card: estimated in the design, measured after install, and saved on its
`# watchdog-cost:` line. It answers one question: is catching this problem worth what the watchdog costs to
run all the time?

## Rows

| Row | What to state | How to measure |
|---|---|---|
| CPU while awake | Per run × runs per day | Timer: `systemctl show <name>-watchdog.service -p CPUUsageNSec` after a run. Hook or script: `time` the detection part |
| Battery | Wakeups it causes, and whether it ever runs or wakes in suspend | Timer interval; check there is no `WakeSystem=` and no RTC alarm |
| Speed | Delay it adds to anything the user waits on (suspend, resume, boot, login, device plug) | `time` the code that runs inline in the hook or rule |
| Memory | Only for long-running followers | `systemctl show <name>-watchdog.service -p MemoryCurrent` |
| Disk and logs | Report size × expected events; journal lines it adds per day; extra kernel debug output | `du -sh /var/log/<name>-watchdog`; `journalctl -u <unit> --since -1d \| wc -l` |
| Misfire risk | What a false positive does, and what limits it (guards, cooldown) | Reasoning from the guards |
| Upkeep | Hard-coded IDs or models that break when hardware changes | Grep the script for IDs |

Mention a tiny row in a few words, or leave it out. Claude usage needs no row: the watchdog itself runs no
agent, and a session only starts when the user clicks a notification.

## Verdict

End with one line: worth it or not, and why. Flag it as **not worth it** and propose the simpler route when:

- a direct fix exists (config, parameter, update, part);
- the problem happened once and left no pattern;
- the watchdog's own cost is close to the harm it prevents (a 1 s timer to save a few seconds a month);
- it would add noticeable delay to suspend, resume, boot or login.

## Example: the first two watchdogs, measured 2026-11-08

| Row | bluetooth-watchdog (timer, 1 min) | sleep-watchdog (sleep hook) |
|---|---|---|
| CPU while awake | ~22 ms a run, ≤1440 runs a day (~30 s CPU a day) | 0 between sleeps |
| Battery | Negligible; idle in suspend, never wakes it | 0 in sleep; never wakes the laptop |
| Speed | — | ~0.4 s added to each suspend and each resume (two sysfs snapshots) |
| Disk and logs | Reports only on a fault; 3 journal lines a minute | ~650 KB; kernel PM debug messages left on |
| Misfire risk | Bluetooth drops for seconds; 30-min cooldown | Unneeded hibernate, loses nothing; only lid closed + on battery |
| Upkeep | Tied to adapter 8087:0033 | Generic laptop logic |
| Verdict | Worth it while the adapter keeps failing | Worth it; the only real cost is the resume delay |
