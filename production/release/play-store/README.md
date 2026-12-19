# Google Play store images

Made 2026-12-19 from the app itself (no mock-ups). Upload each file in the Play Console under
**Grow > Store presence > Main store listing** (and add the Portuguese listing as a translation).

| File | Where in the Play Console | Size | Rule it meets |
|---|---|---|---|
| `icon-512.png` | App icon | 512 x 512, PNG, 16 KB | 512 x 512, PNG, up to 1 MB. A full square: Play rounds the corners itself, so the corners are filled with the icon's blue. |
| `<locale>/feature-graphic.png` | Feature graphic | 1024 x 500, PNG, no alpha | Exactly 1024 x 500, PNG or JPEG, no transparency. |
| `<locale>/phone-screenshots/01..08` | Phone screenshots | 1080 x 1920 (9:16), PNG | 2 to 8 screenshots, each side 320 to 3840 px, long side at most 2x the short side, up to 8 MB. |

`en-US/` is for the default (English) listing and `pt-BR/` for the Brazilian Portuguese
translation. The numbers give the upload order; the first two or three are what shoppers see first.

| # | Screen |
|---|---|
| 01 | Learn path with XP and streak |
| 02 | A lesson (Naked Pair) |
| 03 | The daily drill (find the X-Wing) |
| 04 | Solving a puzzle, with Undo, Pencil and Clear |
| 05 | Daily tab: the daily puzzle and the daily drill |
| 06 | The solver explaining a step |
| 07 | Learn path in dark mode |
| 08 | A drill in dark mode |

The progress in the pictures (a few lessons done, 160 XP, a 6 day streak) is made up for the
shots; nothing comes from a real save.

## Not included

- **Tablet screenshots** (7 and 10 inch): optional. Without them the listing still publishes;
  Play only recommends them for tablet visibility.
- **Promo video**: optional.
- **Text** (name, short description of up to 80 characters, full description of up to 4000), the
  privacy policy URL, and the content rating questionnaire: not images, so not made here.

## How to make them again

```sh
# screenshots (needs a window; one run per language and theme), for example:
godot --path . -s res://tools/store/capture_store_screenshots.gd -- --lang=pt_BR --theme=light --out=<folder>
# feature graphic:
tools/store/make_feature_graphic.sh assets/icon/icon.png <learn.png> <drill.png> "<title>" "<tagline>" <out.png>
```
