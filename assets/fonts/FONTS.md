# Bundled fonts

All fonts here are redistributed under the SIL Open Font License 1.1. The
licence texts sit next to the files they cover.

| File | Family | Weight | Licence |
|---|---|---|---|
| `Barlow-Regular.ttf` | Barlow | 400 | `OFL-Barlow.txt` |
| `Barlow-Medium.ttf` | Barlow | 500 | `OFL-Barlow.txt` |
| `Barlow-SemiBold.ttf` | Barlow | 600 | `OFL-Barlow.txt` |
| `BarlowCondensed-SemiBold.ttf` | Barlow Condensed | 600 | `OFL-BarlowCondensed.txt` |
| `BarlowCondensed-Bold.ttf` | Barlow Condensed | 700 | `OFL-BarlowCondensed.txt` |
| `MabuCJK-Subset.ttf` | MabuCJK (subset of Noto Serif SC) | 700 | `OFL-NotoSerifSC.txt` |

## Why there is a CJK subset

馬步 (mǎ bù — horse stance) is the app's name and its only exercise, and it
appears on the splash, the Train tab, the countdown and the Settings subtitle.
Neither Barlow family has CJK coverage, so without help Android substitutes an
arbitrary system font (or draws tofu when the device has no CJK font at all).

`MabuCJK-Subset.ttf` carries exactly two glyphs, 馬 (U+99AC) and 步 (U+6B65),
cut from **Noto Serif SC** at weight 700. It is 3.7 kB instead of 25 MB, so the
whole app stays small and fully offline. The styles that draw 馬步 set
`fontFamilyFallback: ['MabuCJK']` after their Latin family, so digits and
Latin letters keep the Barlow look.

Reproduce it with:

```bash
pip install fonttools
# Pin the variable font to the Bold instance, then keep only 馬步.
python -m fontTools.varLib.instancer NotoSerifSC[wght].ttf wght=700 \
  --output NotoSerifSC-700.ttf
python -m fontTools.subset NotoSerifSC-700.ttf --text="馬步" \
  --layout-features='' --no-hinting --desubroutinize --drop-tables+=DSIG \
  --name-IDs="*" --recalc-bounds --output-file=MabuCJK-Subset.ttf
```

`test/assets_test.dart` reads the cmap straight out of the bundled file and
fails if either glyph goes missing.

Noto Serif SC is licensed under the SIL Open Font License 1.1, which permits
bundling and subsetting a modified copy as long as the licence travels with it
(see `OFL-NotoSerifSC.txt`) and the font is not sold on its own.
