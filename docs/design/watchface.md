# Watchface design spec — "Orbit"

Target: Xiaomi Smart Band 9 Pro, AMOLED, 336 × 480 px, portrait.
Reference mockup: [`watchface-mockup.png`](watchface-mockup.png) (source: `watchface-mockup.svg`, rendered with the Inter font at 1.5x: `rsvg-convert -z 1.5`).

## Intent

Glucose is the hero: readable in under a second, at arm's length, in any light.
Everything else (time, steps, sleep, battery) is quiet and stays where the eye expects it.
Minimal, but not empty: one ring gives the glucose value a context (where it sits relative to the target range) without a chart.

## Layout (px, origin top-left)

| Zone | Content | Position | Style |
| --- | --- | --- | --- |
| Top | Time `HH:MM` (24 h) | centered, baseline y = 92 | 64 px, semibold, ink |
| Top | Date (`lun. 30 nov.`) | centered, baseline y = 125 | 21 px, semibold, muted |
| Center | Range ring | center (168, 262), radius 104, stroke 10, 270° sweep with the gap at the bottom | see "Ring" |
| Center | Glucose value | centered, baseline y = 282 | 78 px, bold, state color |
| Center | Trend arrow + delta | centered, baseline y = 316 | arrow 22 px semibold state color, delta 17 px muted |
| Center | Data age (`il y a 2 min`) | centered, baseline y = 356 | 18 px, semibold, muted (ink when stale) |
| Bottom | Steps · Sleep · Battery | 3 columns centered at x = 56 / 168 / 280; icon top y = 404 (center ≈ 415), value baseline y = 449 | icon 22 px high muted (battery 27 × 22), value 22 px semibold ink |

Fonts: the band's system font (`MiSans`), weights as close as available to the table above.
All text must fit at the extreme values below without overlapping the ring.
A tap on the sleep column opens the band's sleep page (native tap zone, 96 × 72 px at x = 120, y = 398).

## Ring

- The ring maps glucose (mg/dL) to an arc that starts at the bottom-left (135°) and runs clockwise to the bottom-right (405°).
- The mapping is piecewise so the target range gets half of the ring:

| mg/dL | ring fraction |
| --- | --- |
| ≤ 40 | 0.00 |
| 70 | 0.15 |
| 180 | 0.65 |
| 250 | 0.85 |
| ≥ 400 | 1.00 |

- The 70 and 180 anchors are the low and high settings, not fixed values: the target range always covers fractions 0.15 → 0.65, so the pre-rendered static layer stays valid for any thresholds (ADR-04).

- Layers, back to front: full track (`track`), target band between the low and high thresholds (`zone`), two 1.5 px tick marks at the thresholds (`muted`), the value arc from 0 to the current value (state color, 90 % opacity; `stale` color at 35 % opacity when stale), and a marker ring at the current value (radius 11, 4 px stroke in state color, black fill).
- The thresholds come from the settings at the top of `main.lua` (defaults 70 and 180), never hard-coded in drawing code.

## Colors

| Token | Hex | Use |
| --- | --- | --- |
| `bg` | `#000000` | background (true black saves AMOLED power) |
| `ink` | `#F2F5F7` | time, stat values |
| `muted` | `#8A96A3` | date, delta, age, icons |
| `track` | `#1C2329` | ring track |
| `zone` | `#173A31` | target band on the ring |
| `in_range` | `#5EE6B4` | low ≤ value ≤ high |
| `high` | `#FFB547` | high < value ≤ 250 |
| `very_high` | `#FF7A45` | value > 250 |
| `low` | `#FF5A6E` | value < low |
| `stale` | `#6B7680` | data older than 10 min |

Color is never the only signal: the arrow, the ring position and the strike-through carry the same information.

## States

| State | Rule | Rendering |
| --- | --- | --- |
| Fresh | age ≤ 10 min | value in state color, full ring |
| Stale | 10 min < age ≤ 30 min | value and arc in `stale`, value struck through (4 px line, as wide as the value text + 16 px, at least 140 px), age text in `ink` |
| Very stale | age > 30 min, no data, or invalid data | value shows `---`, no value arc, no arrow, age text says how old the last value is (or "no data") |
| Low battery | battery < 20 % | battery icon in `high` color |
| Battery level | battery ≥ 20 % | icon fill in 20 % steps; the text gives the exact value |
| Sleep unavailable | the sleep data source returns nothing | the sleep column shows `--` |

## Trend arrows

Draw arrows as small PNG images (the system font may not contain these glyphs).

| xDrip+ trend | Arrow |
| --- | --- |
| DoubleUp | ⇈ |
| SingleUp | ↑ |
| FortyFiveUp | ↗ |
| Flat | → |
| FortyFiveDown | ↘ |
| SingleDown | ↓ |
| DoubleDown | ⇊ |
| NOT COMPUTABLE, RATE OUT OF RANGE, missing | no arrow |

## Data sources

| Value | Source |
| --- | --- |
| Glucose, trend, delta, timestamp | JSON file written by the band app (path: see `docs/research/`) |
| Steps | system data source `healthStepCount` |
| Sleep duration | system data source `healthSleepDuration`, in hours with a fraction (raw value / 256), `--` if absent; confirmed on the band |
| Battery | system data source `systemStatusBattery` |
| Time and date | system time data sources |

## Text and locale

- All user-visible strings live in one table at the top of `main.lua`, with `fr` (default) and `en` entries.
- Formats: steps with a thin space as the thousands separator (`8 412`), sleep as `7 h 12`, battery as `87 %`.
- Units: mg/dL by default; mmol/L supported through the settings (one decimal, ring mapping converted).

## AOD (always-on) variant

Time (same position) and glucose value with arrow only, in `muted`: no date, no delta, no age, no ring, no bottom row. Stale and very-stale rules still apply.

## Performance

- Redraw on a 15–30 s timer; pause it in `pageOnPause` and resume it in `pageOnResume`.
- Pre-render static layers (track, zone, ticks) once; only the value arc, marker and texts change.

## Clarifications (ADR-04)

Recorded after the first asset pass (see `docs/DECISIONS.md`, ADR-04, and `assets.md`); none of them changes the validated look.

1. Ring anchors follow the threshold settings, so `ring_static.png` never needs regenerating. Reason: the spec gives the target range half of the ring whatever the thresholds.
2. Stale strike-through width = value text width + 16 px, minimum 140 px. Reason: a fixed 140 px line does not cover a 3-digit value such as `401`.
3. AOD shows the time, the value and the arrow only. Reason: the spec listed them as the only AOD elements; the date and delta are left out to keep the AOD minimal.
4. Battery icon fill in 20 % steps (`icon_battery_20` … `icon_battery_100`, `icon_battery_low` under 20 %). Reason: a few pre-rendered images instead of a drawn fill; the exact value is in the text.
5. Stale value arc at 35 % opacity (90 % when fresh). Reason: as in the validated mockup, the arc steps back so the eye goes to the struck-through value and the `ink` age text; the dimming is a second, non-color signal of staleness.
6. Larger secondary text (owner request, 2026-12-06: the date was hard to read on the band): date 16 → 19 px (baseline 120 → 123), age 14 → 16 px (baseline 342 → 343), bottom values 19 → 22 px (baseline 448 → 449), icons 18 → 22 px (battery 22 × 18 → 27 × 22, top 409 → 404). Glucose value, time and ring are unchanged. Checked with the worst cases (`mer. 30 sept.`, `il y a 29 min` next to the marker at 401, `99 999`, `10 h 59`, `100 %`): nothing touches the ring or leaves the panel. Comparison: `renders/text-size-before-after.png`.
7. Date and age larger again and semibold (owner answer to CP-11, "change first"): date 21 px semibold (baseline 125), age 18 px semibold (baseline 356). On the band, "semibold" is `MiSans-Demibold` (hypothesis: only seen in commented samples; the face falls back to `MiSans-Regular`). The age line moves down from 343 to 356: at 18 px semibold, `il y a 29 min` next to the marker at 401 and `pas de données` between the ring ends touched the ring up to baseline 350; 356 leaves a few pixels of margin even with the wider fallback font of the renders. Bottom row unchanged from clarification 6.
