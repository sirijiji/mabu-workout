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
    lineHeight: 1.45
  body-medium:
    fontFamily: "Noto Sans"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.4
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
  mark:
    fontFamily: "Source Serif 4, MabuCJK"
    fontSize: "64px"
    fontWeight: 700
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
    glyphColor: "{colors.cinnabar}"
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
the 馬步 seal and restrained type.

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

- **Cinnabar** (#D65A3A): the seal frame, the 馬步 characters, stat values, the
  live ring, the record-free state, the active navigation icon, and the one
  filled action per screen. It is the only warm colour in the product.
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
**Hanzi:** MabuCJK, a two-glyph subset of Noto Serif SC (OFL) for 馬步

**Character:** A transitional serif with bookish authority, against a quiet
humanist sans. The serif measures the hold and names the page; the sans explains
and labels. All static instances carry `tnum`, so the live clock and the ledger
figures cannot shift as digits change. The 馬步 glyphs come from a serif cut
because the seal is a stamp, not a UI icon.

### Hierarchy

- **Display** (Source Serif 4, 700, 96): the countdown number.
- **Display Medium** (Source Serif 4, 600, 76, tabular): the running hold.
- **Headline** (Source Serif 4, 600, 30): History, Settings, and the countdown
  instruction.
- **Title** (Source Serif 4, 600, 26): ledger stat values, in cinnabar or
  celadon.
- **Body Large** (Noto Sans, 400, 16): supporting copy and the Train subtitle.
- **Body Medium** (Noto Sans, 400, 14): subtitles and dialog questions.
- **Label** (Noto Sans, 500, 12, 1.4 tracking, uppercase): stat labels, weekday
  initials, the NEW RECORD stamp.
- **Action** (Noto Sans, 600, 18, 1.6 tracking, uppercase): START HOLD only.
- **Wordmark** (Source Serif 4, 400, 22, 2.4 tracking): the splash title.

### Named Rules

**The Serif Measures Rule.** Durations, stat values, day headings and hold rows
are set in Source Serif 4. Buttons, labels, paragraphs and navigation are set in
Noto Sans. No paragraph is set in the serif.

**The Hanzi Fallback Rule.** Every style that draws 馬步 sets
`fontFamilyFallback: ['MabuCJK']`. Tofu is a failure.

**The Tabular Clock Rule.** The running hold, the saved duration in a dialog
and the reminder time use tabular figures.

## Layout

Single column, phone first, vertically centred. Train is a centred column with
24 px padding: a 148 px seal, a sans subtitle, a ruled three-column ledger band,
a 48 px gap, then a full-width 64 px action. Timer centres one ring, 220 px in
the countdown and up to 280 px while running, with actions below; while the
hold runs, the 96 px stance shadow joins the ring above it when the window is
tall enough, or beside it when the window is short but wide. History opens
with a serif heading and a 28 x 2 px cinnabar rule, then the week chart on a
ruled baseline, then a virtualised list of day headings and holds. Settings
opens with the same heading and rule, then a ruled reminder row and time row.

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

A square cinnabar frame, 7 percent inner padding, with 馬 above 步. The two
characters live in one `Text('馬步')` forced to wrap by a narrow box, so the mark
has one semantic-free string and only MabuCJK draws it. It uses
`TextScaler.noScaling` and is excluded from semantics. Sizes: 148 on Train,
176 on the splash, 84 muted in the empty history.

### Ledger Band

Three equal columns between a top and bottom hairline, separated by 1 px
vertical rules that stretch to the full height of the stat block through an
intrinsic-height row. Value first (serif 26, cinnabar; celadon for a live
streak), then the uppercase label 4 px below. No card fills, no gaps wider than
the rules. A large text scale shrinks the value inside its column rather than
overflowing it, while the rules keep spanning the taller block.

### Navigation

Material 3 bar on nav ink with a 1 px top hairline, three destinations: Train,
History, Settings. No indicator pill. The selected icon is cinnabar and its
label paper; inactive icons and labels are muted. Twenty-four px icons, 12 px
labels. Train carries a custom one-colour horse-stance glyph (head, upright
torso, fists at the waist, wide bent legs) that inherits the navigation icon
theme; History keeps the clock-arrow and Settings the gear. From 600 dp the
same destinations move to a rail. The shell is an IndexedStack, so tab state
survives switching.

### Timer Ring (signature)

The countdown ring is 220 px with an 8 px cinnabar stroke on the surface track,
draining over the 5 second countdown with a 400 ms ease-out tween. The running
ring is 280 px with an 8 px inside-aligned stroke, filling against the personal
best (or against 60 seconds before any best exists). Both are upper bounds: the
ring takes the smaller of its cap and the window, and the readout scales down
inside it. The readout is 76 px tabular serif. Best or First hold sits below in
12 px muted. Past the best, the ring turns celadon and a NEW RECORD stamp (1 px
celadon outline, 2 px radius, uppercase 12 px, 2.4 tracking) fades in over
300 ms. Under reduced motion the tweens collapse to a single frame. The hold
start and the first instant of a record each cue one short haptic; the record
cue fires once per hold, never on every tick.

### Stance Shadow (signature)

The icon is `assets/images/mabu-stance.png`, a 384 x 384 RGBA PNG generated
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

Seven equal slots on a 48 px track, seconds as the unit, so a 40 second day is
visible. A day with holds is an 18 px-wide cinnabar tally stroke with 2 px top
corners; a zero day is a 2 px hairline stub. A continuous 1 px baseline runs
under every slot, aligned with the 24 px page text spine. A one-letter weekday
initial in the label style sits 8 px below; a day with holds prints its total
beneath it in tabular 12, so bar height never has to be read on its own. The
total line is a reserved slot whose height follows the text scale, so zero
days keep their initial on the same baseline and print no number. Each total
keeps a horizontal gutter and scales down inside its own slot, so totals never
touch at 2.0 text scale. The chart stays visible when history is empty.

### History Rows

A day heading is serif 16 w600 in paper over a bottom hairline. Recent days
read `Today, 0:49 total` and `Yesterday, 1:35 total`; older days read
`Mon 30 Nov, 5:00 total`, adding the year only when it is not the current one.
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
on and a control-border outline when off. Both rows open with a 24 px muted icon
(bell, alarm) so their titles share one text spine. The time row shows a serif
20 tabular time in paper; above a 1.3 text scale the time drops beneath the
label so no word breaks mid-word. Alarms are scheduled in the device's IANA
local zone, read through `flutter_timezone`, so the chosen time is the time the
phone uses, including DST.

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
every drawable density. Source layers live in `assets/icon/` and are
regenerated with `dart run flutter_launcher_icons`.

## Do's and Don'ts

### Do:

- **Do** keep the app dark-only; one ink `ThemeData`, no light theme.
- **Do** keep one filled cinnabar surface per screen.
- **Do** express structure with 1 px hairlines and ruled bands.
- **Do** use paper or muted for text, never pure white.
- **Do** set 馬步 with `fontFamilyFallback: ['MabuCJK']`.
- **Do** use tabular figures on the running hold and saved durations.
- **Do** respect `MediaQuery.disableAnimationsOf`; collapse tweens to zero.
- **Do** keep the paper grain overlay above the app, non-interactive and
  outside the semantics tree.
- **Do** use the stance shadow as a dimmed countdown cue and a full-strength
  hold companion, pairing it beside the ring before hiding it.
- **Do** keep generated icon provenance beside the design docs, not in
  `assets/`.

### Don't:

- **Don't** add shadows, glows, gradients or blurred halos.
- **Don't** turn stat rows, settings or history into cards.
- **Don't** use celadon for anything that has not been earned.
- **Don't** add a second warm hue, gold, or dragon ornament.
- **Don't** use Japanese dojo signals, or call the product a dojo.
- **Don't** set body copy in the serif or headings in the sans.
- **Don't** animate forever; the timer's only loop is real progress.
