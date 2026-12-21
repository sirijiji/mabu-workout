---
name: Mabu Workout
description: A lamplit Chinese training hall for one exercise, hold your horse stance.
colors:
  ink: "#171310"
  surface: "#221C16"
  hairline: "#3A3127"
  control-border: "#7A6A58"
  nav-ink: "#12100C"
  paper: "#F2EADA"
  muted: "#B9AC97"
  cinnabar: "#D65A3A"
  cinnabar-text: "#E07052"
  celadon: "#8FBF9F"
  error: "#E5654A"
typography:
  display:
    fontFamily: "Source Serif 4"
    fontSize: "96px"
    fontWeight: 700
    lineHeight: 1
    fontFeature: "tnum"
  display-medium:
    fontFamily: "Source Serif 4"
    fontSize: "76px"
    fontWeight: 600
    lineHeight: 1
    fontFeature: "tnum"
  headline:
    fontFamily: "Source Serif 4"
    fontSize: "30px"
    fontWeight: 600
    lineHeight: 1.1
  title:
    fontFamily: "Source Serif 4"
    fontSize: "26px"
    fontWeight: 600
    lineHeight: 1.1
  body-large:
    fontFamily: "Noto Sans"
    fontSize: "16px"
    fontWeight: 400
    lineHeight: 1.5
  body-medium:
    fontFamily: "Noto Sans"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.5
  label:
    fontFamily: "Noto Sans"
    fontSize: "12px"
    fontWeight: 500
    letterSpacing: "1.4px"
  action:
    fontFamily: "Noto Sans"
    fontSize: "18px"
    fontWeight: 600
    letterSpacing: "1.6px"
  wordmark:
    fontFamily: "Source Serif 4"
    fontSize: "22px"
    fontWeight: 400
    letterSpacing: "2.4px"
rounded:
  hairline: "2px"
  control: "8px"
  surface: "4px"
spacing:
  xs: "8px"
  sm: "12px"
  md: "16px"
  lg: "24px"
  xl: "32px"
  xxl: "48px"
components:
  action-primary:
    backgroundColor: "{colors.cinnabar}"
    textColor: "{colors.ink}"
    typography: "{typography.action}"
    rounded: "{rounded.control}"
    height: "64px"
  action-outline:
    backgroundColor: "transparent"
    textColor: "{colors.muted}"
    borderColor: "{colors.control-border}"
    rounded: "{rounded.control}"
    height: "52px"
  ledger-band:
    backgroundColor: "transparent"
    borderColor: "{colors.hairline}"
    valueColor: "{colors.cinnabar}"
    labelColor: "{colors.muted}"
  seal-mark:
    borderColor: "{colors.cinnabar}"
    silhouetteColor: "{colors.cinnabar}"
    borderWidth: "clamp(1.5px, size x 0.014, 3px)"
  navigation:
    backgroundColor: "{colors.nav-ink}"
    selectedIcon: "{colors.cinnabar}"
    selectedLabel: "{colors.paper}"
    inactive: "{colors.muted}"
---

# Design System: Mabu Workout

## Overview

**Creative North Star: "The Lamplit Hall" (燈下武館)**

The app is a Chinese training hall after dark, bound and printed as a martial
manual. The ground is ink, the text is warm paper, one cinnabar seal marks what
matters, and celadon glaze marks what has been earned. Nothing is glossy. There
are no cards, no pills, no gradients and no glow: the page is ruled with
hairlines, the numbers are set in a serif, and the only filled warm surface is
the action you came to press.

The world is explicitly Chinese martial arts, not a gym and not a Japanese
dojo. The internal framing is 武館, the training hall. Dragon, gold and
calligraphy-brush ornament are refused; the identity is carried by ink, paper,
the cinnabar stance seal and restrained type.

Used in an evening practice, standing in the stance with the phone set down or
held at a distance. The interface therefore speaks in large serif numerals and
few words, and it never fidgets.

**Key Characteristics:**

- Dark only. One ink scheme, no light theme.
- Cinnabar is the only warm colour and the only seal.
- Celadon is earned: streak, record, saved.
- Stamped, not glowed: no shadows, no gradients, no bloom.
- Ruled, not carded: 1 px hairlines and ledger bands.
- Paper, not white: text is #F2EADA, never #FFFFFF.
- Source Serif 4 measures; Noto Sans speaks.
- One paper tooth over every surface, from a tiled texture.

## Colors

A single ink ground, warm paper text, one cinnabar accent and one celadon
glaze. Contrast is measured against the ink ground: paper 15.4:1, muted 8.3:1,
cinnabar 4.7:1, cinnabar-text 5.8:1, celadon 8.9:1, ink on cinnabar 4.7:1 and
control-border 3.54:1. Cinnabar-text is the lighter cut for text actions: on
the dialog surface it is 5.3:1, where raw cinnabar would only reach 4.3:1.
Control-border is the stronger cut for interactive outlines: on surface it is
3.24:1, where the decorative hairline would only reach 1.32:1.

### Primary

- **Cinnabar** (#D65A3A): the seal frame and the stance silhouette inside it,
  stat values, the live ring, the record-free state, the active navigation icon,
  and the one filled action per screen. It is the only warm colour in the
  product.
- **Cinnabar Text** (#E07052): text-only actions (Cancel, Discard, OK) where
  they sit on ink or on the dialog surface. Never a fill, border or glyph.

### Secondary

- **Celadon** (#8FBF9F): a live streak, the record ring, the NEW RECORD stamp,
  and the saved check. Achievement only.

### Tertiary

- **Error** (#E5654A): the theme error colour, with ink text. Reserved for
  failures; destructive confirmations continue to use the cinnabar action.

### Neutral

- **Ink** (#171310): screen background and native launch ground.
- **Surface** (#221C16): dialogs, snackbars and the ring track. Never a card.
- **Hairline** (#3A3127): decorative 1 px rules, chart baselines, dialog
  hairlines and dividers. Never an interactive control boundary.
- **Control Border** (#7A6A58): interactive boundaries only: the outlined
  secondary button, the off switch track and enabled picker fields. Clears the
  3:1 non-text contrast threshold on ink (3.54:1) and surface (3.24:1).
- **Nav Ink** (#12100C): the navigation surfaces, one step deeper than the page.
- **Paper** (#F2EADA): primary text and the live numerals.
- **Muted** (#B9AC97): secondary copy, labels, inactive navigation, empty states.

### Named Rules

**The One Seal Rule.** Cinnabar may fill exactly one surface per screen, and
that surface is an action: START HOLD, or Save in a dialog. Seal outlines,
glyphs, tally strokes and text do not count as fills, but no second filled
cinnabar block is allowed.

**The Earned Celadon Rule.** Celadon appears only where the user has earned
something: a streak, a passed best, a saved hold. It is never ordinary emphasis.

**The Paper Not White Rule.** Text uses paper or muted. Pure white is not part
of the palette.

## Typography

**Display Font:** Source Serif 4 (400, 600, 700; tabular figures verified)
**Body Font:** Noto Sans (400, 500, 600, 700)
**Hanzi:** MabuCJK, a two-glyph subset of Noto Serif SC (OFL) for 馬步 in copy,
prompts and notifications

**Character:** A transitional serif with bookish authority, against a quiet
humanist sans. The serif measures the hold and names the page; the sans explains
and labels. All static instances carry `tnum`, so the live clock and the ledger
figures cannot shift as digits change. The 馬步 hanzi in copy come from a serif
cut because the manual is printed, not a UI icon set. The seal itself carries
the generated stance silhouette, not type.

### Hierarchy

- **Display** (Source Serif 4, 700, 96): the countdown number.
- **Display Medium** (Source Serif 4, 600, 76, tabular): the running hold.
- **Headline** (Source Serif 4, 600, 30): History, Settings, and the countdown
  instruction.
- **Title** (Source Serif 4, 600, 26): ledger stat values, in cinnabar or
  celadon.
- **Body Large** (Noto Sans, 400, 16, 1.5 line height): supporting copy and the
  Train subtitle.
- **Body Medium** (Noto Sans, 400, 14, 1.5 line height): subtitles, dialog
  questions and error notices.
- **Label** (Noto Sans, 500, 12, 1.4 tracking, uppercase): stat labels, weekday
  initials, the NEW RECORD stamp.
- **Action** (Noto Sans, 600, 18, 1.6 tracking, uppercase): START HOLD only.
- **Wordmark** (Source Serif 4, 400, 22, 2.4 tracking): the splash title.

### Named Rules

**The Serif Measures Rule.** Durations, stat values, day headings and hold rows
are set in Source Serif 4. Buttons, labels, paragraphs and navigation are set in
Noto Sans. No paragraph is set in the serif.

**The Hanzi Fallback Rule.** Every text style that draws 馬步 in copy, prompts
or notifications sets `fontFamilyFallback: ['MabuCJK']`. Tofu is a failure. The
seal mark draws the silhouette asset instead and contains no text.

**The Tabular Clock Rule.** The running hold, the saved duration in a dialog
and the reminder time use tabular figures.

## Layout

Single column, phone first, vertically centred. Train is a centred column with
24 px padding: a 148 px seal, a sans subtitle, the ruled three-column ledger
band, a quiet two-tab mode row (`Free hold` / `Level guidance`), an optional
guided level summary, then a full-width 64 px action. The ledger leads and the
mode row sits with the action. Above a 1.0 text scale the ledger reflows into
three ruled rows and the action is pinned below the scrolling practice, so
START HOLD stays on the first paint.
Timer centres one ring, 220 px in the countdown and up to 280 px while running,
with actions below; at enlarged text the ring caps grow to 320 px and 340 px
with tighter inner padding so the readout still scales. While the hold runs,
the 96 px stance shadow joins the ring above it when the window is tall enough,
or beside it when the window is short but wide. A multi-set guided session adds
a `Set N of M` line above the countdown ring and top-aligned above the running
ring; the rest phase and summary use the same 560 px column, centered scroll and
ruled stat band, with the summary action kept on screen at 2.0 text. History
opens with a serif
heading and a 28 x 2 px cinnabar rule, then the week chart on a ruled baseline,
then a virtualised list of day headings and holds; the whole page scrolls
together in a `CustomScrollView` so an enlarged chart never squeezes the list.
Settings opens with the same heading and rule, then a ruled reminder row and
time row.

The spacing rhythm is 8, 12, 16, 24, 32, 48. Padding is generous because the
phone sits at a distance during a hold. From 600 dp the bottom bar becomes a
navigation rail. Train and Settings cap their column at 560 px; History caps
content at 840 px and the week chart at 560 px. On a short window (under 560 px
tall) the seal yields at every text scale, so the ledger and the pinned START
HOLD both stay on the first paint.

### Named Rules

**The Ruled Page Rule.** Structure comes from 1 px hairlines: ledger band rules,
day-heading rules, the navigation hairline and the week chart baseline. Cards
with fills are not used for structure.

## Elevation & Depth

There is no elevation. Every surface sits flat on the ink page and separates by
hairline and tone alone. Dialogs and snackbars use the surface tone with a
1 px radius 4 outline and no shadow. Nothing glows: the previous ember CTA
shadow, ring halo and splash bloom are removed. Depth is a printed-page idea,
not a lighting idea.

### Named Rules

**The Stamped Not Glowed Rule.** No `BoxShadow`, no blur, no gradient. If an
element needs to stand out, it gets a rule, a stamp frame or a colour.

## Shapes

The vocabulary is printed and cut, not soft. The seal is a square outline with
a border between 1.5 and 3 px. Buttons are 8 px rectangles. Dialogs and
snackbars are 4 px. The record stamp is a 2 px radius outlined rectangle. Week
bars are 18 px-wide tally strokes with 2 px top corners on a 1 px baseline.
Navigation has no pill and no stadium shape. Circles exist only in the timer
ring and the switch knob.

## Components

### Buttons

- **Shape:** 8 px radius. The Train action is 64 px tall and full width; timer
  actions are 52 px tall with a 140 px minimum.
- **Primary:** solid cinnabar, ink label, Noto Sans 18 w600, 1.6 tracking,
  uppercase. Press scales the whole surface to 0.98 over 120 ms, or not at all
  when animations are disabled.
- **Secondary:** transparent with a 1 px control-border outline and muted label.
- **Text:** cinnabar-text label, no fill, no border; clears AA on both ink and
  the dialog surface.
- **Dialog primary:** the same filled cinnabar rectangle, used for Save and
  Delete.

### Seal Mark (signature)

A square cinnabar frame carrying the generated horse-stance silhouette from
`assets/images/mabu-stance.png`, tinted to the seal colour with `Image.asset`.
It replaced the former 馬步 hanzi mark while keeping the stamp frame and
one-colour treatment. The frame uses `clamp(1.5px, size x 0.014, 3px)` and 5
percent inner padding on top of the asset's own 10 percent margin, so the figure
fills about 82 percent of the seal, matching the launcher icon. The asset is
decorative: it is excluded from semantics and fixed-size, so it does not follow
the system text scale. Sizes: 148 on Train, 176 on the splash, 84 muted in the
empty history.

### Ledger Band

Three equal columns between a top and bottom hairline, separated by 1 px
vertical rules that stretch to the full height of the stat block through an
intrinsic-height row. Value first (serif 26, cinnabar; celadon for a live
streak), then the uppercase label 4 px below. No card fills, no gaps wider than
the rules. Above a 1.0 text scale the band reflows into three ruled rows
(Value above label, 1 px horizontal rules between them), so values and labels
take the full system size instead of shrinking inside fixed columns. Each stat
is one `Semantics` node labelled `Best, 0 seconds` (label then value) with its child
text excluded, so TalkBack pairs the number with its name. While the first
stats query runs, `_LedgerSkeleton` holds the same band with `stats-loading`
semantics instead of flashing false zeros.

### Training Mode Selector

A quiet ruled two-tab row below the ledger, grouped with the action rather
than the identity: `Free hold` and `Level guidance`, with a bottom hairline and
no outer box. Intrinsic height lets both segments grow when 2.0 text wraps;
minimum height is 48 px. The selected side is paper w600 with a 2 px cinnabar
underline; the unselected side is muted w500. Neither side is filled, so
`START HOLD` stays the only filled cinnabar surface. Each segment is a
`Semantics(button, selected, label, onTap)` target.

Tapping `Level guidance` opens a surface `showModalBottomSheet` (4 px top
radius, scrollable to 80 percent of window height) titled `Choose a level`.
Five ruled rows show level number, name, target and typical pace; the level
suggested by the current best says `Suggested by your best` in muted, and the
selected level says `Selected` in paper; neither uses celadon and neither is a
badge. Rows expose a button role and `onTap` for TalkBack. Choosing a level
stores `training_mode=guided` and `guided_level` in SharedPreferences and shows
a compact ruled summary on Train: `Level N · Name`, the target, and a
`Change level` text action (stacked at large text). Tapping `Free hold` stores
`training_mode=free`, keeps the remembered level and hides the summary. Missing
preferences default to free hold, so existing users are not interrupted. The
same `TrainingModeController` is shared with Guide and the Timer.

### Navigation

Material 3 bar on nav ink with a 1 px top hairline, four destinations: Train,
History, Guide, Settings. No indicator pill. The selected icon is cinnabar and
its label paper; inactive icons and labels are muted. Twenty-four px icons,
12 px labels. Train carries a custom one-colour horse-stance glyph (head,
upright torso, fists at the waist, wide bent legs) that inherits the navigation
icon theme; History keeps the clock-arrow, Guide the open book and Settings the
gear. From 600 dp the same destinations move to a rail whose main group is
scrollable, so four tall labels fit a 2.0 text scale in landscape without
clipping. The shell is an IndexedStack, so tab state survives switching.

### Guide

A 560 px reading column with the same serif heading and cinnabar rule as
History and Settings. Two underline tabs with 52 px targets: Stance and Levels.
The Stance tab is setup steps, a safety note, a 12-row FAQ accordion and source
credits. FAQ rows use `ExpansionTile` inside a `Semantics(expanded:)` wrapper
and hairline dividers; answers stay collapsed until tapped. The Levels tab
opens with a ruled two-column milestone band (stacked at enlarged text) built
from the saved best, then the five levels as ruled blocks with target, typical
pace, focus and basis, followed by lineage, long-endurance and safety notes.
The band shows a `guide-loading` skeleton while the first best query runs so it
never flashes a false 0s. All content is bundled offline from
`lib/content/stance_guide.dart`; the level mapping lives in
`lib/data/guide_levels.dart` and full source links in
`docs/mabu-stance-guide.md`. No content is gamified, gated or mirrored on Train.

The Guide also carries three locally generated Qwen-Image 2.1 schemas, each
between top and bottom hairlines with a fixed aspect ratio, a muted caption and
an `Image.asset` semantic label. Stance opens with the front/side alignment
diagram (red floor and spine guides, deep-green knee dots, cinnabar numerals
1-5 matching the setup steps) and places the knee-tracking comparison after the
steps. Levels places the five-figure ascending-steps diagram after its intro;
the steps are dark warm stone so the cinnabar path and celadon dots clear 3:1
contrast. Images never carry layout text that must scale; captions and numbered
steps stay real text for 2.0 text scale and TalkBack. Provenance is in
`docs/mabu-stance-guide.md`.

Each `_LevelBlock` in Levels carries a `Follow this level` text action with a
level-specific semantic label (`Follow Level 2, First minute`) and a tap
action. It sets the shared training mode to that level and becomes a disabled
paper `Following this level` while selected, never celadon. Selecting a level
in Guide immediately updates the Train summary and the guided timer target.

The milestone band and followed level are separate facts: the band caption
reads `Best-hold milestone: Level N, Name` from personal best, followed by a
second line `Following: Level N, Name` or `Following: Free hold`. Level rows
use sentence-case `Level N` and single muted sentences for `Typical pace:` and
`Why this level:` rather than tracked uppercase micro-labels.

Each figure is a button with its semantic label and opens an `Enlarged diagram`
dialog containing `InteractiveViewer` (1x to 4x) with a Close control, so the
baked callout numerals can be inspected at large text scales. Captions remain
scalable text and end with `Tap to enlarge.` The alignment figure carries an
immediate legend (`1 Feet · 2 Knees · 3 Depth · 4 Spine and hands · 5 Breath`);
the levels figure lists `1 Learn the shape · 2 First minute · 3 Steady three ·
4 Traditional five · 5 Deep practice`; the knee check caption names `OK` and
`FAULT` directly.

### Timer Ring (signature)

The countdown ring is 220 px with an 8 px cinnabar stroke on the surface track,
draining over the 5 second countdown with a 400 ms ease-out tween. The running
ring is 280 px with an 8 px inside-aligned stroke, filling against the personal
best (or against 60 seconds before any best exists). Both are upper bounds: the
ring takes the smaller of its cap and the window, and the readout scales down
inside it. At text scales above 1.0 the caps grow to 320 px (countdown) and
340 px (running) and inner padding drops to 10 percent / 8 percent so the
readout keeps the full scaled size longer. The readout is 76 px tabular serif.
Best or First hold sits below in 12 px muted. In free mode, past the best the
ring turns celadon and a NEW RECORD stamp (1 px celadon outline, 2 px radius,
uppercase 12 px, 2.4 tracking) fades in over 300 ms. In guided mode the ring
fills toward the selected level's target seconds (30 per set for Learn the
shape, then 60, 180, 300 and 900), the bottom line reads `Level N · target
30s`, the stamp says `TARGET` when reached and the ring turns celadon then;
the guided cue haptic fires once at target instead of on a personal-best
record. The guided target label also sits under the countdown ring and carries
`Key('guided-target')`. In a multi-set session, `Set N of M` (`Key('guided-set')`)
sits above the ring with the same sentence-case body style, not a badge.
Under reduced motion the tweens collapse to a single
frame. In free mode the hold start and first record cue each a short haptic;
in guided mode the start and target each cue once, never every tick. Optional
audio cues (`Audio cues` in Settings, on by default) play six bundled Opus
clips once per hold on the same clock thresholds: hold at start, halfway at
half the level target or current best, ten seconds before the level target or
best (only when the best exceeds 10 seconds), then target reached in guided
mode or new record in free mode. If halfway and ten seconds cross together,
both latches close and only ten seconds plays. Guided rest plays `Rest over`
only when it expires, never on `Skip rest`. Every cue is best effort and
swallowed on failure, so the hold never depends on audio. For
TalkBack, each countdown second is a live region (`5 seconds`), the running readout
speaks its unit (`1 minute 5 seconds`), and a static
running-phase live region announces `Hold started` once, switching to
`New record` in free mode or `Target reached` in guided mode. The ring label
is `Level N target progress` in guided mode. A failed save stays in the Save
hold dialog as an `ErrorNotice` with the frozen duration until Save is retried,
Discard is chosen, or back dismisses the dialog.

### Guided Session

`GuidedSessionScreen` orchestrates a level's sets around ordinary `TimerScreen`
routes. Each set pops back an explicit saved `Session` or a cancelled result;
the session never saves on its own. After a saved set, if sets remain, the rest
view counts down the level's `restSeconds` from the injected clock (45 seconds
for Level 1) with a cinnabar ring, a live-region readout (`Key('rest-readout')`),
`Set N of M complete`, `Next: Set N+1 of M`, a muted breathing hint, and
`Skip rest` / `End session` actions. The next set starts automatically when the
rest expires or after Skip rest; expiration plays the `Rest over` cue when audio
is enabled, while Skip rest stays silent. Cancelling or discarding the first set leaves
without a summary; ending during rest or discarding a later set closes with the
sets already saved.

The summary uses the same serif heading and cinnabar rule: `Session complete`
or `Session ended`, `Level N · Name`, a ruled three-stat band (`Sets`,
`Total`, `Best set`, stacked at enlarged text) with keys `summary-sets`,
`summary-total` and `summary-best`, a muted `Next milestone: ...` line derived
from the best set via `milestoneForBest`, and a full-width `Done` button
(`Key('summary-done')`). Best set turns celadon only when it reaches the level
target. `TrainScreen` shows a snackbar `Saved N set(s) · 10s total` after a
summary and refreshes the ledger. No new tables or preferences are added: each
set is a normal `Session` row.

### Stance Shadow (signature)

The icon is `assets/images/mabu-stance.png`, a 512 x 512 RGBA PNG generated
locally in ComfyUI with Z-Image Turbo (provenance and prompt in
`docs/mabu-stance.md`). It is tinted muted, stays out of semantics, and fades
in once per phase over 360 ms.

- **Countdown cue:** a 72 px, 68 percent opacity version sits between "Get into
  your 馬步" and the ring, so the pose is shown while there is still time to
  take it. It yields when the window is under 520 px tall.
- **Running shadow:** a 96 px full-strength version joins the running ring. It
  stacks 16 px above the ring when the ring area is tall enough for a 200 px
  ring, moves 24 px beside the ring when the window is short but wide enough
  (at least 96 + 24 + 160 px), and hides only when neither pairing fits. Shadow
  and ring are centred as one cluster; the ring keeps its 280 px cap.

### Week Bars (signature)

At the default text scale, seven equal slots on a 48 px track, seconds as the
unit, so a 40 second day is visible. A day with holds is an 18 px-wide cinnabar
tally stroke with 2 px top corners; a zero day is a 2 px hairline stub. A
continuous 1 px baseline runs under every slot, aligned with the 24 px page
text spine. A one-letter weekday initial in the label style sits 8 px below; a
day with holds prints its total beneath it in tabular 12, so bar height never
has to be read on its own. The total line is a reserved slot whose height
follows the text scale, so zero days keep their initial on the same baseline
and print no number.

Above a 1.0 text scale the chart reflows into seven horizontal ruled rows: a
three-letter weekday, a tally stroke proportional to the day total, and the
printed total at the full scaled size. No total is squeezed by `FittedBox` at
large text; the chart grows vertically and the history scroll view carries the
extra height. The chart stays visible when history is empty, and its rows keep
the same spoken weekday/duration labels as the vertical bars.

### History Rows

A day heading is serif 16 w600 in paper over a bottom hairline. Recent days
read `Today, 49s total` and `Yesterday, 1m 35s total`; older days read
`Mon 30 Nov, 5m total`, adding the year only when it is not the current one.
Day differences are computed from UTC calendar dates so a 23 or 25 hour DST
day never shifts Today/Yesterday.
A hold row is a 3 x 20 px cinnabar tally stroke followed by the duration in
serif 18 tabular, with a visible delete icon in muted whose touch target is
48 x 48 px. Long press also deletes, after the same confirmation.

While the first query runs, the heading and a ruled skeleton hold the layout
instead of a bare spinner. With no holds, the seal and "No holds yet." sit
above a second line of guidance; inside the shell that state also offers
Start a hold, which switches to Train. The empty state scrolls, so a 2.0 text
scale or a short landscape window never clips the message.

### Settings

Ruled rows, not cards, capped at 560 px like the practice column: a top and
bottom hairline around the reminder switch, with the cinnabar switch track when
on and a control-border outline when off. A second ruled row below the reminder
and time rows carries the `Audio cues` switch (`Key('audio-cues-switch')`),
icon `volume_up_outlined`, and subtitle `Short spoken cues during a hold`;
its preference `audio_cues_enabled` defaults to on. Rows open with a 24 px
muted icon (bell, alarm, speaker) so their titles share one text spine. The
time row shows a serif
20 tabular time in paper; above a 1.3 text scale the time drops beneath the
label so no word breaks mid-word. Alarms are scheduled in the device's IANA
local zone, read through `flutter_timezone`, so the chosen time is the time the
phone uses, including DST. Platform aliases such as `GMT`/`UTC` and fixed
offsets such as `GMT+01:00` resolve to the matching zone or fixed-offset
location. Failures appear in a persistent `ErrorNotice` below the rows: it
stays until dismissed, retried or resolved, and says the old time is still set
when a reschedule fails. Permission denial tells the user to enable
notifications for Mabu Workout in Android Settings. While a toggle or
reschedule is in flight, the affected control shows a progress indicator and
is disabled so repeat taps cannot start a second request. The launch reminder
re-arm failure uses a persistent themed `MaterialBanner` with Dismiss instead
of a snackbar.

Every failure that leaves a decision open is persistent; only the non-critical
"Saved 30s hold" confirmation is a timed snackbar. `ErrorNotice` and the
banner's live-region text keep the message available to screen readers.

Tapping the time opens the forced 24-hour picker, which belongs to the same
page: a 4 px radius surface dialog with a 1 px hairline and no elevation. Input
mode is the default, with two ink fields outlined in control-border (serif 40
tabular numerals), a serif 22 dialog title and uppercase labels. Text actions
use cinnabar-text. The dial toggle stays available and themed with an ink dial
plate, paper hand and paper selected value, so no selector becomes a second
filled cinnabar surface. The Material picker's fixed geometry caps its own
title and labels at 1.2x so the dialog cannot overflow at a 2.0 system text
scale.

### Splash

Ink full screen, a 176 px seal pressed in over 420 ms (scale 1.04 to 1.0, fade
in), then "Mabu Workout" in serif 22 with 2.4 tracking. It holds for at least
700 ms while the database opens. If the database cannot open, a live-region
message ("Couldn't open your records.") and Retry replace nothing: the seal
stays. The native launch frame and
the Android 12 splash use the same ink #171310, so there is no visible seam.

### Native Assets

The launcher icon is the filled cinnabar seal square carrying the generated
paper horse-stance silhouette on ink; no system icon contains a Chinese
character. The adaptive foreground keeps the seal inside the 66 dp safe zone;
the monochrome layer is the same stance silhouette in white for Android 13
themed icons. The notification small icon is a white stance alpha mask at
every drawable density; `android/app/src/main/res/raw/keep.xml` retains it
through R8 resource shrinking because the notification plugin resolves it by
name at runtime. Source layers live in `assets/icon/` and are regenerated with
`dart run flutter_launcher_icons`.

## Do's and Don'ts

### Do:

- **Do** keep the app dark-only; one ink `ThemeData`, no light theme.
- **Do** keep one filled cinnabar surface per screen.
- **Do** express structure with 1 px hairlines and ruled bands.
- **Do** use paper or muted for text, never pure white.
- **Do** set 馬步 in copy and prompts with `fontFamilyFallback: ['MabuCJK']`;
  the seal mark uses the silhouette asset, never text.
- **Do** use tabular figures on the running hold and saved durations.
- **Do** reflow stats, week totals and timer rings at enlarged text instead of
  shrinking text to fit fixed columns; keep a 1.5 body line height.
- **Do** keep failure messages visible until retried, resolved or dismissed;
  reserve timed snackbars for non-critical confirmations.
- **Do** give each stat one semantic label (name then value) and announce
  countdown, hold start and new record changes through live regions.
- **Do** keep Guide content offline, researched, attributed and framed as
  guidance rather than a rank; merge it into the Lamplit Hall rules and type.
- **Do** pair FAQ expansion with an explicit `expanded` semantics flag and
  keep the milestone band stacked at enlarged text.
- **Do** keep free hold as the default, mark the selected mode with a
  cinnabar underline rather than a fill, and let Guide and Train share one
  persisted level choice. Keep the ledger and evidence above the mode row and
  pin START HOLD at large text.
- **Do** keep image guide marks above 3:1 against their local background.
- **Do** respect `MediaQuery.disableAnimationsOf`; collapse tweens to zero.
- **Do** keep the paper grain overlay above the app, non-interactive and
  outside the semantics tree.
- **Do** use the stance shadow as a dimmed countdown cue and a full-strength
  hold companion, pairing it beside the ring before hiding it.
- **Do** keep generated icon provenance beside the design docs, not in
  `assets/`.

### Don't:

- **Don't** add shadows, glows, gradients or blurred halos.
- **Don't** turn stat rows, settings, history or guide blocks into cards.
- **Don't** use celadon for anything that has not been earned.
- **Don't** add a second warm hue, gold, or dragon ornament.
- **Don't** use Japanese dojo signals, or call the product a dojo.
- **Don't** set body copy in the serif or headings in the sans.
- **Don't** animate forever; the timer's only loop is real progress.
