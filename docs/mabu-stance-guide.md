# Mabu stance guide: sources and level rationale

The Guide tab turns this research into an offline FAQ and a five-level ladder.
It is general information, not medical advice. The app copy is deliberately
shorter; this note keeps the full source trail, illustration provenance and
reasoning for maintainers.

## What the sources agree on

- Start with short holds and correct form, not maximum duration. Beginner
  classes commonly use 3 sets of 20-30 seconds, or 30 seconds to 1 minute.
- Start higher than pictures suggest. Thighs near parallel is a later goal.
- Keep each knee tracking over the toes and never let it collapse inward.
- Keep the spine upright, weight even, shoulders relaxed, and breathe slowly
  and naturally rather than holding the breath.
- Stop when the shape breaks. Thigh burn and shaking can be normal; sharp or
  pinching joint pain, dizziness, or loss of natural breathing is a stop signal.
- Regular practice matters more than one long session. Traditional guidance
  recommends a competent instructor because small alignment errors are easy to
  miss alone.
- Schools differ on duration and form. Long static holds, brief repeated
  stances, and standing-meditation practices are all real traditions.

## Master benchmarks

### Grandmaster Wong Kiew Kit, Shaolin Wahnam

From [The Horse Stance](https://shaolin.org/general-2/horse-stance.html):

- Start with about 1 minute, or 10 breaths.
- Add 1-2 breaths after every 3 sessions.
- Two minutes after 2-3 months is already a real achievement; most beginners
  cannot hold half a minute correctly.
- A 5-minute hold is the minimum reasonable attainment for basic stance
  training, and may take about 3 months of daily practice.
- A 15-minute hold is "done well" by modern standards. Hours-long holds are
  attributed to old masters, not presented as a beginner target.
- Relax physically and mentally, keep correct form, practice one session daily,
  and learn from a competent instructor.

### Dr. Yang Jwing-Ming and David Grantham, YMAA

From [Tai Chi Qigong Practice Foundation](https://ymaa.com/articles/2026/02/tai-chi-qigong-practice-foundation):

- Ma bu is used for rooting: stay for 5 minutes, then extend in 5-minute
  increments toward 30-60 minutes.
- This is standing-meditation/rooting practice in a qigong context. It is a
  specialist tradition, not the required beginner entry point.

### Grandmaster Doc-Fai Wong, Choy Li Fut

From [Is It Important to Hold the Horse Stance for a Long Time?](https://plumblossom.net/Articles/Inside-Kung-Fu/Sept2008/index.html)
(Inside Kung-Fu, September 2008):

- Long static holds are not necessary in his view of kung fu training.
- Choy Li Fut's Ng Lun Ma holds each stance briefly across a long form, taking
  up to two hours for the full sequence.
- Holding only one static stance mainly builds that stance's endurance.

### Other stance teachers

- [Yee's Hung Ga Kung Fu Academy](https://www.yhginverness.com/the-horse-stance/)
  teaches wide feet, knees over the feet, a straight back, fists at the waist,
  and about 4-5 slow breaths per minute.
- [Shifu Adrian Chan-Wyles, Ch'an Dao](https://www.chandao.co.uk/gongfu-horse-stance-training.html)
  counts breaths from 5 and builds toward 10, 15, 20 and beyond without moving.

## Beginner and safety sources

- [Head Academy: Horse Stance for Beginners](https://headacademy.com.au/horse-stance-for-beginners-how-to-do-it-and-why-kung-fu-students-train-it/)
  recommends 20-30 second holds with rest, adding seconds only when the last
  round felt steady; stop on sharp pain, dizziness, or joint pain; check with a
  doctor or physiotherapist for existing knee, hip or back problems.
- [Shaolin Worldwide: The 5 Shaolin Stances](https://www.shaolinww.com/blogs/shaolin-kung-fu-training-in-china-guides-schools-retreats/shaolin-stances-beginners-guide)
  suggests starting at 30 seconds, building toward 3 minutes, with 5 minutes as
  the old benchmark before forms; stop the set when the shape breaks.
- [Body.Mind: Mabu and Low Stances](https://bodymindljubljana.si/en/blog/mabu-and-low-stances/)
  describes a beginner starting at 30 seconds to 1 minute, 2-3 minutes after
  months of regular training, and calls inward knee collapse the key safety
  fault.

## Guide illustrations

The three Guide schemas are locally generated, not stock assets. They were
rendered in local ComfyUI 0.49.0 with Qwen-Image 2.1
(`qwen-image-2.1-UC-fp8.safetensors`, `qwen3vl_8b_int8_convrot.safetensors`,
`qwen_image_2.1_vae_bf16.safetensors`, 40 steps, cfg 1, `euler` / `simple`):

- `assets/images/guide-alignment.png` (1024 x 768, seed 20261221): front and
  side alignment diagram with red floor and spine guides and green knee dots.
- `assets/images/guide-levels.png` (1024 x 640, seed 20261222): five horse
  stance silhouettes on ascending steps with a rising red path and green
  milestone dots.
- `assets/images/guide-knee-check.png` (1024 x 512, seed 20261225): correct
  knee tracking on the left and inward knee collapse with red warning arrows on
  the right.

Post-processing in Pillow grades the near-black backgrounds to the app's ink
`#171310`, adds cinnabar Source Serif 4 numerals 1-5 to the alignment and level
figures, removes the green guide lines from the fault panel of the knee check,
and darkens the green lines and dots on ivory to `#267658` (4.6:1). The level
steps are mapped to dark warm stone (`#1C1712` to `#383026`) so the cinnabar
path clears 3.3:1 and the celadon dots 6.2:1, with the ivory figures staying
unmapped. The app places each image between hairlines with a caption and an
accessible semantic label; the numbered setup steps and levels carry the
scalable text. Each figure is a button with an immediate legend and opens an
`InteractiveViewer` enlarged diagram dialog (1x to 4x) for inspecting the
callout numerals.

## Training mode targets

`TrainingModeController` stores `training_mode` (`free` or `guided`) and
`guided_level` (1-5) in SharedPreferences; missing preferences mean free hold.
The guided timer goal for each level is `targetSeconds`: 30 per set
for Learn the shape, then 60, 180, 300 and 900 seconds. Level 1 also carries
`sessionSets: 3` and `restSeconds: 45`; levels 2-5 carry one set and no rest.
Guided mode fills the ring toward that target, earns celadon at `TARGET`, and
cues one haptic at the target rather than on a personal-best record. Free mode
keeps the best-ring and NEW RECORD behavior. During a guided session each set is
a normal timer save, the rest between sets counts down automatically with
`Skip rest` and `End session`, and the closing summary reports sets completed,
total time, best set and the next best-hold milestone. No history or stats
migration is involved because every set is an ordinary saved hold.

## Level ladder used in the app

The app measures one clean hold, so the ladder uses single-hold milestones for
levels 2-5. Level 1 stays in sets because that is how beginners start.

| Level | Name | Target | Rough horizon | Basis |
|---|---|---|---|---|
| 1 | Learn the shape | 3 sets of 20-30 seconds, high stance, full rest | First 1-2 weeks | Modern beginner classes |
| 2 | First minute | One clean 1-minute hold, or 3 sets of 30-45 seconds | First weeks | Wong Kiew Kit's beginner start |
| 3 | Steady three | One clean 3-minute hold | 2-6 months of regular practice | Modern school progressions |
| 4 | Traditional five | One clean 5-minute hold | Often 3-6+ months of daily practice | Wong Kiew Kit's minimum reasonable attainment |
| 5 | Deep practice | One clean 10-15 minute hold | 6-12+ months | Wong Kiew Kit's "done well"; YMAA intermediate/advanced tradition |

Long endurance of 30-60+ minutes is shown as a separate lineage-specific note,
not as level 6. The levels are guidance, never a rank or a locked feature. Time
is only one measure; form comes first.

## Milestone mapping

`lib/data/guide_levels.dart` maps the saved best hold to the current level:

| Best hold | Current level | Next milestone |
|---|---|---|
| under 1m | 1, Learn the shape | 1m |
| 1m to 2m 59s | 2, First minute | 3m |
| 3m to 4m 59s | 3, Steady three | 5m |
| 5m to 14m 59s | 4, Traditional five | 15m |
| 15m or more | 5, Deep practice | Top level |

The milestone is shown only inside the Guide tab. Nothing changes on Train or
in the timer.
