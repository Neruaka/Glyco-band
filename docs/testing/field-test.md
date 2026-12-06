# Field test: 7 days

Goal: prove the chain holds in everyday use, not only once. Run it after the install guide is followed from scratch.

## Rules for the log

- Write **times, durations and differences only**. Never write a real glucose value in this file: the repository is public. For a comparison write `same` or the gap in mg/dL (for example `+4`), never the values.
- Times are local, 24-hour, `HH:MM`.
- If the file is edited in a clone, commit nothing that contains a real reading.

## Setup (day 0)

| Item | Value |
| --- | --- |
| Start date and time | |
| Band firmware | |
| Gadgetbridge version | |
| Bridge app version | |
| xDrip+ version | |
| Face version | |
| Phone model and Android version | |
| Battery saver and optimization settings applied (list per app) | |
| Band battery at start (%) | |
| Phone Bluetooth/Gadgetbridge notification visible? | |

## Success criteria

Adapted from the project guide.

| # | Criterion | Result | Notes |
| --- | --- | --- | --- |
| 1 | The face shows the same value as xDrip+, at least 3 comparisons a day, for 7 days in a row | | |
| 2 | No outage longer than 15 min, except while Bluetooth was off on purpose | | |
| 3 | Data older than 10 min is always marked stale, and older than 30 min is never shown | | |
| 4 | Steps, sleep and heart rate appear in Gadgetbridge each morning and match the band | | |
| 5 | Band battery life lower than the usual week by at most 20 % | | |
| 6 | No band crash or reboot caused by the face | | |
| 7 | No hypo/hyper alarm of any kind on the band | | |

## Daily log

One row per day. "Mismatch" means the face and xDrip+ differed by more than one reading step; write the gap, not the values. "Outage" means the face showed stale or `---` while xDrip+ had a current reading.

| Day | Date | Comparisons done (time and result: same / gap) | Outages (start, duration, suspected cause) | Stale marked correctly? (y/n) | Hidden after 30 min? (y/n / not seen) | Steps match Gadgetbridge? | Sleep shown? | Band battery (morning % / evening %) | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | | | | | | | | | |
| 2 | | | | | | | | | |
| 3 | | | | | | | | | |
| 4 | | | | | | | | | |
| 5 | | | | | | | | | |
| 6 | | | | | | | | | |
| 7 | | | | | | | | | |

## Incident log

One line per incident, in time order.

| Date | Start | Duration | What the face showed | Cause suspected | xDrip+ ok? | Gadgetbridge connected? | Recovered by itself? |
| --- | --- | --- | --- | --- | --- | --- | --- |
| | | | | | | | |

Cause shortlist: Bluetooth off, phone restarted, band restarted, xDrip+ closed, Gadgetbridge killed, battery saver, sensor warm-up or signal loss, real weather overwrote the fields, unknown.

## Scheduled scenarios during the week

Do each once and note the result in the incident log. IDs refer to `docs/testing/test-plan.md`.

| Day | Scenario | Done | Result |
| --- | --- | --- | --- |
| 1 | CON-01 Bluetooth off for 20 min | | |
| 2 | CON-04 phone restart | | |
| 3 | CON-05 band restart | | |
| 3 | SRC-01 xDrip+ closed for 15 min | | |
| 4 | CON-06 Gadgetbridge force-stopped for 15 min | | |
| 5 | DEV-02 always-on display during an evening | | |
| 5 | PWR-02 overnight with the phone idle, outage check in the morning | | |
| 6 | DEV-01 face reinstall while shown | | |
| 7 | SRC-07 trigger a real weather update, if the owner wants to test it | | |

## Band battery measurement

Compare against a usual week without the face (note it from habit, no health data).

| Measure | Usual week | This week |
| --- | --- | --- |
| Percent lost per day (average) | | |
| Estimated full-charge autonomy (days) | | |
| Difference (must be 20 % or less) | | |

Also note the phone: extra battery use shown by Android for the bridge, Gadgetbridge and xDrip+ (percent per app).

## Sign-off

| Item | Done |
| --- | --- |
| All seven days logged | |
| All criteria filled in | |
| List of things to fix written below | |

Things to fix:

1.
