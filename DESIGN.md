---
name: Mabu Workout
description: A dark, ember-lit dojo for one exercise, hold your horse stance.
colors:
  ember: "#F97316"
  ember-deep: "#EA580C"
  night-slate: "#0F172A"
  charcoal-stone: "#1F2937"
  graphite: "#374151"
  midnight-ink: "#111C30"
  bone: "#F8FAFC"
  ash: "#CBD5E1"
  jade: "#22C55E"
  signal-red: "#EF4444"
typography:
  display:
    fontFamily: "Barlow Condensed"
    fontSize: "96px"
    fontWeight: 700
    lineHeight: 1
  display-medium:
    fontFamily: "Barlow Condensed"
    fontSize: "76px"
    fontWeight: 700
    lineHeight: 1
    fontFeature: "tnum"
  headline:
    fontFamily: "Barlow Condensed"
    fontSize: "28px"
    fontWeight: 600
  title:
    fontFamily: "Barlow Condensed"
    fontSize: "26px"
    fontWeight: 600
  body:
    fontFamily: "Barlow"
    fontSize: "16px"
    fontWeight: 400
  label:
    fontFamily: "Barlow"
    fontSize: "12px"
    fontWeight: 500
    letterSpacing: "1.1px"
  action:
    fontFamily: "Barlow"
    fontSize: "20px"
    fontWeight: 700
    letterSpacing: "1.2px"
  mark:
    fontFamily: "Barlow Condensed, MabuCJK"
    fontSize: "72px"
    fontWeight: 700
rounded:
  sm: "4px"
  card: "18px"
  pill: "32px"
spacing:
  xs: "8px"
  sm: "12px"
  md: "16px"
  lg: "24px"
  xl: "32px"
  xxl: "48px"
components:
  button-primary:
    backgroundColor: "{colors.ember}"
    textColor: "{colors.night-slate}"
    typography: "{typography.action}"
    rounded: "{rounded.pill}"
    height: "64px"
  button-outline:
    backgroundColor: "transparent"
    textColor: "{colors.ash}"
    rounded: "{rounded.pill}"
    height: "52px"
  card:
    backgroundColor: "{colors.charcoal-stone}"
    rounded: "{rounded.card}"
    padding: "16px"
  stat-value:
    textColor: "{colors.ember}"
    typography: "{typography.title}"
  navigation-bar:
    backgroundColor: "{colors.midnight-ink}"
    textColor: "{colors.ash}"
---

# Design System: Mabu Workout

## Overview

**Creative North Star: "The Ember Hall"**

The app is a training hall at night: dark slate ground, flat stone surfaces, one ember light doing all the work. Nothing in the room asks for attention except the number being held, and the light behind the primary action. The palette is nocturnal and low-chroma everywhere except the accent, so the ember reads as the only source of heat in the space. The implementation calls this palette Night Dojo in `README.md` and `lib/ui/theme.dart`; The Ember Hall is the system's creative framing.

The mood is quiet, disciplined and warm-lit, never competitive or loud. Big condensed numerals carry the practice; Barlow carries the interface around it. Cards are flat slabs with hairline edges, so depth is not a hierarchy tool. Glow belongs to the accent alone and marks the two moments that matter: starting a hold, and passing your best. Records are noticed without being announced, the interface waits, and the practice stays the subject.

**Key Characteristics:**
- Dark only. No light scheme exists, and none should be added without a redesign.
- One chromatic accent, ember, on primary actions, the 馬步 mark, stat values and the live ring.
- Jade is reserved for earned achievement; signal red is reserved for errors.
- Flat cards with 1 px graphite hairlines; no card shadows or tonal elevation steps.
- Glow only from the ember CTA, the record ring and the splash mark.
- Condensed display numerals with tabular figures on the running clock.
- One-shot transitions only, 200 to 400 ms.

## Colors

A nocturnal neutral field with a single ember accent, a jade achievement colour and an unused signal red.

### Primary

- **Ember** (#F97316): the primary action, the live timer ring, the active navigation icon, stat values and the 馬步 mark. It is the only warm colour in the product.
- **Ember Deep** (#EA580C): the second stop of the CTA gradient. It never appears on its own.

### Secondary

- **Jade** (#22C55E): streak value, record ring, NEW RECORD label and the saved check. Achievement only, never general emphasis.

### Tertiary

- **Signal Red** (#EF4444): declared as the theme error colour. No visible component currently uses it; destructive confirmations use the ember primary button instead.

### Neutral

- **Night Slate** (#0F172A): screen background, native launch background, status and navigation bars, and the label colour on ember.
- **Charcoal Stone** (#1F2937): cards, dialogs, snackbars and the timer ring track.
- **Graphite** (#374151): 1 px card borders, dividers, the outlined button border and the zero-day bar stub.
- **Midnight Ink** (#111C30): the bottom navigation bar, one step darker than the stone cards.
- **Bone** (#F8FAFC): primary text and the large numerals.
- **Ash** (#CBD5E1): secondary text, stat labels, inactive navigation icons, empty-state copy.

### Named Rules

**The One Ember Rule.** Ember is the only chromatic accent allowed to carry decoration. One primary action or one live ring per screen; never a background wash. The navigation indicator may tint it at 18% opacity, and that is the ceiling.

**The Earned Green Rule.** Jade appears only where the user has earned something: a streak, a new record, a saved hold. It is never used for ordinary emphasis or success-neutral decoration.

## Typography

**Display Font:** Barlow Condensed (with MabuCJK for the two hanzi, then the platform sans)
**Body Font:** Barlow (with the platform sans)

**Character:** Condensed athletic numerals against a calm grotesque. Barlow Condensed is narrow and upright, built for a number read at arm's length on a floor; Barlow is plain and quiet, the opposite of commentary. The 馬步 pair is drawn from a serif cut of Noto Serif SC because a serif holds the brush-made characters, and only those two glyphs ship.

### Hierarchy

- **Display** (700, 96, line-height 1): the countdown number and the splash mark. One per screen.
- **Display Medium** (700, 76, line-height 1, tabular figures): the running hold readout. Tabular figures keep a live clock from shifting as digits change.
- **Headline** (600, 28): "Get into your 馬步", the only instructional line.
- **Title** (600, 26): stat-card values in their condensed cut, and 14 px bold list titles in the body font.
- **Body** (400, 16): supporting copy, the Train subtitle, empty-state messages.
- **Label** (500, 12, 1.1 tracking): stat labels in uppercase, navigation labels in sentence case.
- **Action** (700, 20, 1.2 tracking, uppercase): the START HOLD label only.
- **Mark** (700, 72 on Train / 96 on splash): the 馬步 characters, Barlow Condensed with MabuCJK fallback.

### Named Rules

**The Read Versus Measure Rule.** Barlow Condensed measures and headlines; Barlow is read. No paragraph, subtitle or navigation label is ever set in the condensed face.

**The Hanzi Fallback Rule.** Every string that contains 馬步 sets `fontFamilyFallback: ['MabuCJK']`. The system must never substitute a CJK font, and tofu is a failure.

**The Tabular Clock Rule.** Only the running hold readout uses tabular figures. Static durations may keep proportional figures.

## Layout

Single-column, phone-first, vertically centred. Train is a centred Column with 24 px padding: the 馬步 mark, a subtitle, a three-card stat row with 12 px gaps, a 48 px gap, then a full-width 64 px CTA. Timer is centred on one ring, 220 px during the countdown and 280 px while running, with a 48 px gap before two 52 px action pills. History opens with a 28 px History heading, then a top chart padded 16 px, a 1 px divider, and a virtualised day list; the seven bar slots divide the width equally, and each hold carries a visible delete action beside the long-press. Settings opens with the same heading and continues as a plain Material list.

The spacing rhythm is 8, 12, 16, 24, 32, 48. Padding is generous because the phone sits at a distance during a hold. At 600 dp and above the bottom bar becomes a navigation rail with the same midnight ink surface. Train caps its column at 560 px; History and Settings cap their content at 840 px and the week chart at 560 px, so a tablet reads rather than stretches. Train and the countdown scroll when a short window or a large font scale would clip them; below 560 dp the practice scrolls above a pinned START HOLD, so the primary action never leaves the first paint. The running timer instead shrinks its ring to whatever the actions leave, so Done is always on screen.

### Named Rules

**The Centred Practice Rule.** The primary screen centres one column and one number. Nothing competes horizontally with the hold.

## Elevation & Depth

Flat surfaces with an accent glow. Cards, dialogs, snackbars and the navigation bar sit at elevation 0 and separate from the background by tone and a 1 px graphite hairline, not by shadow. Depth is carried by three glows, all emitted by the accent: the CTA's ember shadow, the running ring's halo, and the splash mark's bloom. There are no ambient card shadows and no tonal elevation ramp.

### Named Rules

**The Light Is Earned Rule.** A glow appears only on the primary CTA, the record ring and the splash mark. No other surface casts a shadow at rest.

**The Hairline Rule.** Every surface boundary is a 1 px graphite line. Never replace it with a shadow or a lighter surface fill.

## Shapes

Cards use an 18 px radius with a 1 px border. Primary and secondary actions are stadium pills; the Train CTA is a 32 px radius on a 64 px height, effectively a pill. The timer and countdown are full circles with round stroke caps. Week bars are rectangles with 4 px top corners and a 2 px stub for a zero day. There is no sharp-corner card and no clipped image vocabulary. The silhouette is soft, rounded and continuous, with hairlines doing the edge work.

## Components

### Buttons

- **Shape:** stadium, 32 px radius at 64 px height on the CTA, 52 px minimum height inside the timer.
- **Primary:** ember to ember-deep linear gradient, top-left to bottom-right, bone-free label in Night Slate, 20 px Barlow bold at 1.2 tracking, uppercase START HOLD. Box glow ember at 35% alpha, 28 px blur, 10 px downward offset. The Flutter button itself is transparent so the gradient shows through.
- **Secondary:** outlined stadium, 1 px graphite border, ash label, 140 x 52 minimum. Used for Give up.
- **Text:** plain ember-free text button, used for Cancel during the countdown.
- **Dialog primary:** the same filled ember pill, used for Save and Delete. The destructive dialog does not use signal red.

### Cards / Containers

- **Corner Style:** 18 px.
- **Background:** charcoal stone.
- **Shadow Strategy:** none at rest; see Elevation & Depth.
- **Border:** 1 px graphite.
- **Internal Padding:** 16 px vertical, 8 px horizontal in stat cards.
- **Stat card:** value 26 px condensed in ember, or jade for a live streak; label uppercase 12 px Barlow 500, ash, 1.1 tracking, 4 px below the value. Three equal cards per row.

### Inputs / Fields

No text inputs exist. The only input is the Material 24-hour time picker, forced to 24-hour regardless of the phone setting. Its dialog inherits the charcoal surface and the default Material shape.

### Navigation

Material 3 navigation bar, midnight ink surface, three destinations: Train, History, Settings. Active icon ember, inactive ash, 24 px. The active indicator is a pill of ember at 18% alpha; labels are 12 px Barlow 500. The bar sits inside an IndexedStack shell so tab state survives switching. From 600 dp the same three destinations move to a NavigationRail with labels always visible; the breakpoint follows the window, so multi-window and folded states keep the bar.

### Timer Ring (signature)

The countdown ring is 220 px with a 10 px ember stroke on a charcoal track, draining from full to empty over the 5 second countdown with a 400 ms ease-out tween; the number inside is 96 px display. The running ring is 280 px with a 14 px stroke, round caps, inside alignment, filling against the personal best (or against 60 seconds before any best exists). Both are upper bounds: the ring takes the smaller of its cap and the window, and the readout scales down inside it rather than overflowing. When Android's Remove animations setting is on, these tweens and the record fade collapse to a single frame. It is ember until the hold passes the best strictly, then jade, with a jade halo at 25% alpha and 64 px blur plus a NEW RECORD label at 3 px tracking fading in over 300 ms. The running readout is 76 px tabular display medium. Best or First hold sits below in ash 12 px.

### Week Bars (signature)

Seven equal slots, 48 px maximum bar height, seconds as the unit so a 40 second day is visible. Bars are ember with 4 px top corners and 4 px horizontal margins; a zero day is a 2 px graphite stub. A 6 px gap separates the bar track from a one-letter weekday initial in the default small label style. The chart stays visible even when history is empty; only the grouped list below gives way to the empty state.

### Confirmation Dialogs

Flat charcoal stone surface, no elevation treatment, title in the app text theme, a short question as content. Actions are right-aligned: a neutral text button for Cancel or Discard, a filled ember pill for the confirming action. Saving a hold freezes the duration before the dialog opens, so the number in the question is the number that gets saved.

### Splash

Night Slate full screen, the 馬步 mark at 96 px in ember with a 40 px ember bloom at 45% alpha, then "Mabu Workout" in 24 px bone at 1.2 tracking. It holds for at least 700 ms while the database opens; the native launch frame already covers the engine start. If the database cannot open, the mark stays and a live-region message with a Retry button replaces the tagline. The native launch frame and the Android 12 splash use the same Night Slate background, so there is no visible seam.

## Do's and Don'ts

### Do:

- **Do** keep the app dark-only; the incumbent uses a single dark `ThemeData`, with no light theme and no `darkTheme` switch.
- **Do** use ember on exactly one primary action or one live ring per screen.
- **Do** keep cards at elevation 0 with a 1 px graphite border and an 18 px radius.
- **Do** set `fontFamilyFallback: ['MabuCJK']` on every string containing 馬步.
- **Do** use tabular figures on the running hold readout.
- **Do** keep transitions one-shot and inside 200 to 400 ms; use determinate progress, never an infinite spinner.
- **Do** use the 8, 12, 16, 24, 32, 48 spacing rhythm.

### Don't:

- **Don't** introduce a second accent hue or a gradient outside the CTA.
- **Don't** put shadows or tonal elevation on cards, dialogs, snackbars or the navigation bar.
- **Don't** use jade for decoration or for anything that has not been earned.
- **Don't** set body copy, subtitles or navigation labels in Barlow Condensed.
- **Don't** fill large areas with ember; the CTA gradient is the largest ember surface in the app.
- **Don't** add red destructive buttons on your own; the incumbent dialogs confirm with the ember primary action.
- **Don't** animate forever. The only looping surface is the live timer, and its progress is real data.
