# PROTOTYPE - NOT FOR PRODUCTION

# picture-import (story 028)

Status: concluded. The recognizer and its measurements, including 8 real photos, are done. Decision: PROCEED (see "Decision").

Requirement: `design/game-brief.md` item 11 ("from a picture if feasible offline").

## Hypothesis
Plain GDScript and the `Image` class can read a sudoku from a picture on the device, with no network, cloud service or external program: at least 95% of cells correct on clean screenshots and at least 85% on straight photos (the story's proposed thresholds), and at least 95% of printed digits read on both (the bar the user set before the 5 additional photos were read), with unsure cells marked, fast enough for a phone.

## Findings so far
- **Clean screenshots from the app's board: 1458/1458 cells, 18/18 pictures, on desktop and on the emulator.** The 95% threshold is met for this category.
- **Real photos: 6 straight photos read 97.12% of cells and 122/122 printed digits; of 2 tilted photos, one read 74/81 and one found no grid.** See "Real photo results". The other damaged pictures are synthetic and do not predict photos.
- Speed is not the problem so far. Template matching on the 2304x4096 straight photos: a mean of 373 ms on desktop (slowest 441 ms) and 389 ms on the emulator (slowest 452 ms). One limit: the emulator is x86_64 under KVM on this desktop, so it says little about a real ARM phone.
- Template matching is kept over the classifier (see "Digit method comparison").
- The unsure marking caught almost everything, with one known gap: **a digit wiped out by glare reads as an empty cell with no flag** (`synthetic-harsh-smudge-03`, r2c8, both methods). The confidence rules only look at cells where ink was found. Expect this on real photos with glare.
- Fonts matter. The worst picture set on the last held-out run uses a font with unusual shapes (Fantasque Sans Mono, `synthetic-print-07`, `synthetic-combo-06`, `synthetic-rotated-05`): its 9 is misread as 3, 5 or 8. All of those were flagged, but printed puzzles in unusual fonts will need correcting by hand.
- Nothing here is checked on a real phone.

## What is in the folder
| File | What it does |
|---|---|
| `recognizer.gd` | The reader: decode (PNG, JPEG, WebP; applies JPEG EXIF rotation), adaptive threshold, find the grid, fit corners, perspective warp, split into 81 cells, read digits, mark unsure cells |
| `benchmark.gd`, `.tscn` | Benchmark over a manifest, or a one-picture read with `--image=`. Needs only `recognizer.gd`, `assets/` and the pictures |
| `gen_samples.gd`, `.tscn` | Renders `assets/glyphs.png` and the samples. Windowed. Uses `src/` (board view, puzzle data). Fixed seed |
| `train_classifier.gd` | Trains the classifier on the glyph atlas only, never on samples. Writes `assets/classifier_weights.json` |
| `android_bench.sh` | Builds a throwaway project in a work folder, exports a debug APK, runs it on the emulator, saves the report, uninstalls, shuts the emulator down |
| `samples/` | Pictures and `manifest.json`. `samples/photos/` is the drop folder. `samples/rejects/` holds a picture that must not be read as a grid (not in the manifest) |
| `results/` | Saved reports: `desktop.txt`, `emulator.txt`, `desktop_first_holdout_look.txt` |

`samples/`, `assets/` and `results/` have a `.gdignore`, so Godot does not import the pictures. The scripts have no `class_name`, so the prototype stays out of the project's global class list.

## How to run
From the repo root, with `G=/home/enzoitaliano/Documentos/Godot/Godot_v4.7.2-stable_linux.x86_64` and `P=res://prototypes/picture-import`:

```sh
# Benchmark. Options: --method=template|classifier|both, --split=all|tune|holdout|holdout2, --verbose
"$G" --headless --path . $P/benchmark.tscn -- --split=all --out=$PWD/prototypes/picture-import/results/desktop.txt

# Read one picture: prints the puzzle, the unsure mask, corners and time
"$G" --headless --path . $P/benchmark.tscn -- --image=/abs/path/to/picture.jpg

# Regenerate glyphs and samples (windowed, not headless), then retrain
"$G" --path . --windowed --resolution 540x960 $P/gen_samples.tscn -- --step=all
"$G" --headless --path . -s $P/train_classifier.gd

# Emulator (needs ~/Android/Sdk, ~/Android/jdk-17, AVD sudoku_test, export templates 4.7.2)
prototypes/picture-import/android_bench.sh <scratch folder outside the repo>
```

Output of a read: `puzzle` is 81 characters with `.` for empty; `unsure` is 81 characters with `?` on cells to check.

## Add your photos (needed before any decision)
1. Copy your photos into `prototypes/picture-import/samples/photos/`. The story asks for straight photos and a few slightly rotated or unevenly lit ones. PNG, JPEG and WebP work; HEIC does not, so convert it first.
2. Type each photo's answer row by row, 81 characters, `.` for an empty cell. Only the digits printed in the puzzle, not pencil marks.
3. Add one entry per photo to `samples/photos/manifest.json`. `file` is relative to that folder. `category` must start with `photo`; use `photo-straight` or `photo-tilted`, because the threshold applies to straight photos:

   ```json
   {"samples": [
   	{"file": "newspaper-01.jpg", "answer": "53..7....6..195....98....6.8...6...34..8.3..17...2...6.6....28....419..5....8..79", "category": "photo-straight", "split": "photos", "notes": "newspaper, daylight"}
   ]}
   ```

4. Run these. The first does not need the emulator; the second adds the photos to the emulator's run automatically:

   ```sh
   "$G" --headless --path . $P/benchmark.tscn -- --manifest=$P/samples/photos/manifest.json --verbose --out=$PWD/prototypes/picture-import/results/photos_desktop.txt
   prototypes/picture-import/android_bench.sh <scratch folder outside the repo> $PWD/prototypes/picture-import/results/photos_emulator.txt
   ```

The report's `all photos` row is the number to compare with the threshold. Read each photo the first time without changing the recognizer. If it is tuned afterwards, split the photos and report only those not used for tuning.

The drop-folder route was checked once with a copy of a synthetic picture in a temporary folder outside the repo, labelled `photo-straight` only for that check. It proved the manifest and the `all photos` row work. It is not a photo result and is not in any table here. The emulator's photo merge step has since run with the 8 real photos.

## How it works
1. **Grid.** The picture is reduced to at most 640 px. A pixel is ink when darker than 86% of its neighbourhood's mean: a ratio, so a shadow does not change the result. The largest connected ink regions are the candidates.
2. **Corners.** Diagonal extremes give a first guess. Each side is then re-fitted by least squares through the region's outer edge, and the corners are the lines' intersections.
3. **Warp.** A perspective warp from at most 1400 px gives a 324x324 image.
4. **Is it a sudoku?** 7 of the 8 thick-line positions and 12 of the 20 lines must be dark along at least 60% of their length, and no line may run through the middle of cells. Otherwise the next candidate is tried, or the result is "no grid": all cells marked unsure.
5. **Cells.** Otsu's threshold is computed inside each cell. Edge lines and off-centre blobs are dropped. The digit is normalized to 24x24 soft ink.
6. **Digit.** Template or classifier, below.

### Confidence rule
A cell is unsure when any of these holds. None refers to a specific picture:
- Template: best correlation below 0.70, or less than 0.08 above the best template of any other digit. Classifier: top probability below 0.90.
- Ink contrast below 50% of the board's 90th-percentile digit contrast (below 30% it counts as empty).
- Digit height below 38% of the cell interior (below 25% it counts as empty).
- The same digit twice in a row, column or box: both cells.

These values were chosen before the first run and not changed afterwards. The tune set led to only one change: contrast became a share of the paper's brightness instead of a difference, because a board in shadow got 14 false flags.

### Known limits (not handled)
- Rotation near or past 45 degrees: corners would be assigned wrongly. Sideways photos work only through EXIF. Checked with three spliced JPEGs of `synthetic-perspective-01` (orientation 6, 8 and 3): all read correctly. Without EXIF, the sideways copy still "found a grid" and read garbage; all 37 digits it read were flagged. One picture is no evidence that this always happens.
- Curled pages, dark-theme boards.
- Not tested: pencil marks and player-entered digits in screenshots, handwritten digits, a grid touching a dark background.
- A very small grid: `synthetic-harsh-lowres-03` (grid about 140 px wide) gives "no grid". That is safe, but it is a failure.

## Samples and tuning
70 pictures, 70 different puzzles from `src/data/puzzles/`. **0 real photos.** Synthetic pictures are named `synthetic-*` and reported in their own categories; they do not count as photos or toward the photo threshold.

| Split | Pictures | Used for |
|---|---:|---|
| `tune` | 15: `clean-01` to `03`; `synthetic-*-01` | Looked at while developing. Tuning font: Noto Serif. |
| `holdout` | 40: `clean-04` to `12`; the rest of `synthetic-*-02` to `04` | Evaluation. Read once, then **contaminated by one fix** (below). Fonts: Adwaita Sans, Cantarell, Liberation Mono. |
| `holdout2` | 15: `clean-13` to `18`; `synthetic-print-05` to `07`; `combo-05`, `06`; `perspective-05`, `light-05`, `rotated-05`, `harsh-smudge-04` | **The cleanest evaluation.** Generated after the recognizer was frozen, and no change was made after reading it (`recognizer.gd` hash unchanged; the benchmark was run a second time for the saved report, with the same counts). New sizes, puzzles and fonts: Noto Sans Bold, Noto Serif Bold, Fantasque Sans Mono. |

Templates and the classifier know 8 fonts: the app's font (regular and emboldened), Liberation Sans and Serif (regular and bold), DejaVu Sans and Serif. None of the evaluation print fonts are among them, but the clean screenshots use the app's own font, so **the clean results are the easy case by construction.** In the atlas, 2, 5 and 7 in the app-font regular row look heavier than the rest; the cause was not found and it was left as it is.

### What happened to the first held-out read
The first read (`results/desktop_first_holdout_look.txt`, 52 pictures) gave `clean / holdout` 687/729 (94.24%) for template, with 23 wrong and unflagged cells, all in `clean-12`. That picture was a bad sample: at 1280x720 the board overflowed the window and only 6 rows were visible, so its answer could not be read from it. It also exposed a real hole: the recognizer accepted the cropped 9x6 grid as a sudoku and gave a confident wrong reading.

Two changes followed, both general: the mid-cell line check was added to step 4, and `clean-12` was replaced by a 1200x1600 render. The cropped picture is kept in `samples/rejects/` and now gives "no grid", as does `assets/glyphs.png` (no grid at all). The `holdout` numbers below come after that fix, which is why `holdout2` was generated.

## Real photo results
Eight photos from one puzzle booklet, one phone, daylight, 2304x4096, first read with the recognizer unchanged: its code was frozen before any photo was read, and it has not been tuned since. `benchmark.gd` only gained the "printed digits" column. Answers hold the printed digits only.

Desktop command:

```sh
"$G" --headless --path . $P/benchmark.tscn -- --manifest=$P/samples/photos/manifest.json --verbose --out=$PWD/prototypes/picture-import/results/photos_desktop.txt
```

The emulator run is the `android_bench.sh` command above, which merges the photos into its manifest; its result is `results/emulator.txt`. Per-photo counts on the emulator are identical to desktop for both methods; only the times differ.

### Per photo, template, desktop
| picture | category | split | cells | all 81 | ms | wrong flagged | wrong UNFLAGGED | right but flagged | printed digits read |
|---|---|---|---:|---|---:|---:|---:|---:|---:|
| puzzle_1.jpg | photo-rotated-small | photos | 0/81 | NO GRID | 468 | 81 | 0 | 0 | 0/20 |
| puzzle_2.jpg | photo-straight | photos | 80/81 | no | 377 | 1 | 0 | 1 | 20/20 |
| puzzle_3.jpg | photo-rotated-small | photos | 74/81 | no | 373 | 7 | 0 | 1 | 20/20 |
| puzzle_4.jpg | photo-straight | photos | 81/81 | yes | 348 | 0 | 0 | 1 | 20/20 |
| puzzle_5.jpg | photo-straight | photos | 77/81 | no | 441 | 4 | 0 | 1 | 21/21 |
| puzzle_6.jpg | photo-straight | photos | 75/81 | no | 364 | 6 | 0 | 4 | 21/21 |
| puzzle_7.jpg | photo-straight | photos | 81/81 | yes | 339 | 0 | 0 | 1 | 20/20 |
| puzzle_8.jpg | photo-straight | photos | 78/81 | no | 372 | 3 | 0 | 4 | 20/20 |

### Groups, template, desktop
| group (%s) | pictures | cells correct | %% | pictures all correct | no grid | mean ms | max ms | total ms | wrong flagged | wrong UNFLAGGED | right but flagged | printed digits read | digits % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| TOTAL | 8 | 546/648 | 84.26 | 2 | 1 | 385 | 468 | 3081 | 102 | 0 | 13 | 142/162 | 87.65 |
| all photos | 8 | 546/648 | 84.26 | 2 | 1 | 385 | 468 | 3081 | 102 | 0 | 13 | 142/162 | 87.65 |
| all photos / photos | 8 | 546/648 | 84.26 | 2 | 1 | 385 | 468 | 3081 | 102 | 0 | 13 | 142/162 | 87.65 |
| photo-rotated-small | 2 | 74/162 | 45.68 | 0 | 1 | 421 | 468 | 841 | 88 | 0 | 1 | 20/40 | 50.00 |
| photo-straight | 6 | 472/486 | 97.12 | 2 | 0 | 373 | 441 | 2240 | 14 | 0 | 12 | 122/122 | 100.00 |

### Groups, classifier, desktop
| group (%s) | pictures | cells correct | %% | pictures all correct | no grid | mean ms | max ms | total ms | wrong flagged | wrong UNFLAGGED | right but flagged | printed digits read | digits % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| TOTAL | 8 | 546/648 | 84.26 | 2 | 1 | 363 | 502 | 2907 | 102 | 0 | 9 | 142/162 | 87.65 |
| all photos | 8 | 546/648 | 84.26 | 2 | 1 | 363 | 502 | 2907 | 102 | 0 | 9 | 142/162 | 87.65 |
| all photos / photos | 8 | 546/648 | 84.26 | 2 | 1 | 363 | 502 | 2907 | 102 | 0 | 9 | 142/162 | 87.65 |
| photo-rotated-small | 2 | 74/162 | 45.68 | 0 | 1 | 423 | 502 | 846 | 88 | 0 | 2 | 20/40 | 50.00 |
| photo-straight | 6 | 472/486 | 97.12 | 2 | 0 | 344 | 389 | 2061 | 14 | 0 | 7 | 122/122 | 100.00 |

What the photos showed:
- **Straight photos: 472/486 cells (97.12%), 122/122 printed digits, 0 wrong unflagged.** Only 2 of 6 were correct end to end.
- All 14 wrong cells on straight photos are empty cells read as a digit, each flagged unsure. The same is true of the 7 on `puzzle_3`. The cause was not investigated; paper specks and show-through from the other side of the page are candidates.
- Template matching also flags 12 correct cells on straight photos, about 2 per photo.
- **`puzzle_1` found no grid.** It has erased pencil, torn paper, a hand and a second, filled-in grid. The cause was not investigated. No wrong puzzle came out, but no puzzle came out at all.
- **Limits of this evidence:** one booklet, one font, one phone, one light condition. No real-phone timing (the emulator is x86_64 on this desktop). Handwriting and pencil marks are not read.

## Measured results
Godot 4.7.2.stable.official, GDScript. One pass per method, 70 pictures. Times cover decode through the final string and exclude loading templates. "Wrong flagged" includes the 81 cells of the one no-grid picture. **"wrong UNFLAGGED" is the dangerous case**; "right but flagged" is what a player would have to check for nothing.

Desktop command:

```sh
"$G" --headless --path . $P/benchmark.tscn -- --split=all --out=$PWD/prototypes/picture-import/results/desktop.txt
```

Emulator command (AVD `sudoku_test`, x86_64, Android 15, debug APK, `-gpu host -no-window`, KVM):

```sh
prototypes/picture-import/android_bench.sh /tmp/claude-1000/-home-enzoitaliano-Documentos-github-sudoku-apprentice/4fc0a69f-b82b-442a-b5e6-042c7b988cbb/scratchpad
```

### Desktop, template (70 clean and synthetic pictures)
| group (%s) | pictures | cells correct | %% | pictures all correct | no grid | mean ms | max ms | total ms | wrong flagged | wrong UNFLAGGED | right but flagged | printed digits read | digits % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| TOTAL | 70 | 5572/5670 | 98.27 | 62 | 1 | 256 | 402 | 17943 | 97 | 1 | 137 | 1866/1905 | 97.95 |
| all clean | 18 | 1458/1458 | 100.00 | 18 | 0 | 221 | 281 | 3981 | 0 | 0 | 20 | 494/494 | 100.00 |
| all clean / holdout | 9 | 729/729 | 100.00 | 9 | 0 | 218 | 281 | 1966 | 0 | 0 | 10 | 254/254 | 100.00 |
| all clean / holdout2 | 6 | 486/486 | 100.00 | 6 | 0 | 229 | 268 | 1372 | 0 | 0 | 7 | 148/148 | 100.00 |
| all clean / tune | 3 | 243/243 | 100.00 | 3 | 0 | 214 | 235 | 643 | 0 | 0 | 3 | 92/92 | 100.00 |
| all synthetic | 52 | 4114/4212 | 97.67 | 44 | 1 | 268 | 402 | 13961 | 97 | 1 | 117 | 1372/1411 | 97.24 |
| all synthetic / holdout | 31 | 2425/2511 | 96.58 | 28 | 1 | 261 | 382 | 8100 | 85 | 1 | 71 | 812/842 | 96.44 |
| all synthetic / holdout2 | 9 | 719/729 | 98.63 | 5 | 0 | 292 | 402 | 2630 | 10 | 0 | 20 | 212/221 | 95.93 |
| all synthetic / tune | 12 | 970/972 | 99.79 | 11 | 0 | 269 | 377 | 3231 | 2 | 0 | 26 | 348/348 | 100.00 |
| clean | 18 | 1458/1458 | 100.00 | 18 | 0 | 221 | 281 | 3981 | 0 | 0 | 20 | 494/494 | 100.00 |
| synthetic-blur | 4 | 324/324 | 100.00 | 4 | 0 | 222 | 233 | 886 | 0 | 0 | 5 | 109/109 | 100.00 |
| synthetic-combo | 6 | 483/486 | 99.38 | 5 | 0 | 372 | 382 | 2230 | 3 | 0 | 10 | 165/168 | 98.21 |
| synthetic-harsh | 16 | 1207/1296 | 93.13 | 11 | 1 | 234 | 343 | 3752 | 88 | 1 | 54 | 403/433 | 93.07 |
| synthetic-light | 5 | 405/405 | 100.00 | 5 | 0 | 235 | 244 | 1173 | 0 | 0 | 10 | 135/135 | 100.00 |
| synthetic-noise | 4 | 324/324 | 100.00 | 4 | 0 | 244 | 254 | 976 | 0 | 0 | 6 | 102/102 | 100.00 |
| synthetic-perspective | 5 | 405/405 | 100.00 | 5 | 0 | 327 | 345 | 1633 | 0 | 0 | 11 | 143/143 | 100.00 |
| synthetic-print | 7 | 565/567 | 99.65 | 6 | 0 | 225 | 234 | 1576 | 2 | 0 | 10 | 180/182 | 98.90 |
| synthetic-rotated | 5 | 401/405 | 99.01 | 4 | 0 | 347 | 402 | 1736 | 4 | 0 | 11 | 135/139 | 97.12 |

### Desktop, classifier (70 clean and synthetic pictures)
| group (%s) | pictures | cells correct | %% | pictures all correct | no grid | mean ms | max ms | total ms | wrong flagged | wrong UNFLAGGED | right but flagged | printed digits read | digits % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| TOTAL | 70 | 5570/5670 | 98.24 | 60 | 1 | 215 | 358 | 15053 | 99 | 1 | 13 | 1864/1905 | 97.85 |
| all clean | 18 | 1458/1458 | 100.00 | 18 | 0 | 186 | 233 | 3347 | 0 | 0 | 0 | 494/494 | 100.00 |
| all clean / holdout | 9 | 729/729 | 100.00 | 9 | 0 | 184 | 233 | 1657 | 0 | 0 | 0 | 254/254 | 100.00 |
| all clean / holdout2 | 6 | 486/486 | 100.00 | 6 | 0 | 190 | 225 | 1137 | 0 | 0 | 0 | 148/148 | 100.00 |
| all clean / tune | 3 | 243/243 | 100.00 | 3 | 0 | 184 | 205 | 553 | 0 | 0 | 0 | 92/92 | 100.00 |
| all synthetic | 52 | 4112/4212 | 97.63 | 42 | 1 | 225 | 358 | 11706 | 99 | 1 | 13 | 1370/1411 | 97.09 |
| all synthetic / holdout | 31 | 2424/2511 | 96.54 | 26 | 1 | 218 | 315 | 6760 | 86 | 1 | 8 | 811/842 | 96.32 |
| all synthetic / holdout2 | 9 | 718/729 | 98.49 | 5 | 0 | 255 | 358 | 2297 | 11 | 0 | 4 | 211/221 | 95.48 |
| all synthetic / tune | 12 | 970/972 | 99.79 | 11 | 0 | 221 | 313 | 2649 | 2 | 0 | 1 | 348/348 | 100.00 |
| clean | 18 | 1458/1458 | 100.00 | 18 | 0 | 186 | 233 | 3347 | 0 | 0 | 0 | 494/494 | 100.00 |
| synthetic-blur | 4 | 324/324 | 100.00 | 4 | 0 | 181 | 186 | 725 | 0 | 0 | 0 | 109/109 | 100.00 |
| synthetic-combo | 6 | 483/486 | 99.38 | 5 | 0 | 315 | 337 | 1887 | 3 | 0 | 3 | 165/168 | 98.21 |
| synthetic-harsh | 16 | 1207/1296 | 93.13 | 11 | 1 | 187 | 280 | 2987 | 88 | 1 | 5 | 403/433 | 93.07 |
| synthetic-light | 5 | 405/405 | 100.00 | 5 | 0 | 197 | 206 | 986 | 0 | 0 | 0 | 135/135 | 100.00 |
| synthetic-noise | 4 | 323/324 | 99.69 | 3 | 0 | 203 | 216 | 812 | 1 | 0 | 0 | 101/102 | 99.02 |
| synthetic-perspective | 5 | 405/405 | 100.00 | 5 | 0 | 290 | 308 | 1452 | 0 | 0 | 0 | 143/143 | 100.00 |
| synthetic-print | 7 | 565/567 | 99.65 | 6 | 0 | 189 | 197 | 1326 | 2 | 0 | 0 | 180/182 | 98.90 |
| synthetic-rotated | 5 | 400/405 | 98.77 | 3 | 0 | 306 | 358 | 1530 | 5 | 0 | 5 | 134/139 | 96.40 |

### Emulator, template (the same 70 plus 8 photos)
| group (%s) | pictures | cells correct | %% | pictures all correct | no grid | mean ms | max ms | total ms | wrong flagged | wrong UNFLAGGED | right but flagged | printed digits read | digits % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| TOTAL | 78 | 6118/6318 | 96.83 | 64 | 2 | 295 | 929 | 22977 | 199 | 1 | 150 | 2008/2067 | 97.15 |
| all clean | 18 | 1458/1458 | 100.00 | 18 | 0 | 238 | 308 | 4281 | 0 | 0 | 20 | 494/494 | 100.00 |
| all clean / holdout | 9 | 729/729 | 100.00 | 9 | 0 | 240 | 308 | 2157 | 0 | 0 | 10 | 254/254 | 100.00 |
| all clean / holdout2 | 6 | 486/486 | 100.00 | 6 | 0 | 235 | 274 | 1409 | 0 | 0 | 7 | 148/148 | 100.00 |
| all clean / tune | 3 | 243/243 | 100.00 | 3 | 0 | 238 | 259 | 715 | 0 | 0 | 3 | 92/92 | 100.00 |
| all photos | 8 | 546/648 | 84.26 | 2 | 1 | 409 | 543 | 3270 | 102 | 0 | 13 | 142/162 | 87.65 |
| all photos / photos | 8 | 546/648 | 84.26 | 2 | 1 | 409 | 543 | 3270 | 102 | 0 | 13 | 142/162 | 87.65 |
| all synthetic | 52 | 4114/4212 | 97.67 | 44 | 1 | 297 | 929 | 15427 | 97 | 1 | 117 | 1372/1411 | 97.24 |
| all synthetic / holdout | 31 | 2425/2511 | 96.58 | 28 | 1 | 279 | 389 | 8657 | 85 | 1 | 71 | 812/842 | 96.44 |
| all synthetic / holdout2 | 9 | 719/729 | 98.63 | 5 | 0 | 308 | 422 | 2772 | 10 | 0 | 20 | 212/221 | 95.93 |
| all synthetic / tune | 12 | 970/972 | 99.79 | 11 | 0 | 333 | 929 | 3997 | 2 | 0 | 26 | 348/348 | 100.00 |
| clean | 18 | 1458/1458 | 100.00 | 18 | 0 | 238 | 308 | 4281 | 0 | 0 | 20 | 494/494 | 100.00 |
| photo-rotated-small | 2 | 74/162 | 45.68 | 0 | 1 | 468 | 543 | 936 | 88 | 0 | 1 | 20/40 | 50.00 |
| photo-straight | 6 | 472/486 | 97.12 | 2 | 0 | 389 | 452 | 2334 | 14 | 0 | 12 | 122/122 | 100.00 |
| synthetic-blur | 4 | 324/324 | 100.00 | 4 | 0 | 240 | 253 | 962 | 0 | 0 | 5 | 109/109 | 100.00 |
| synthetic-combo | 6 | 483/486 | 99.38 | 5 | 0 | 381 | 391 | 2286 | 3 | 0 | 10 | 165/168 | 98.21 |
| synthetic-harsh | 16 | 1207/1296 | 93.13 | 11 | 1 | 243 | 348 | 3887 | 88 | 1 | 54 | 403/433 | 93.07 |
| synthetic-light | 5 | 405/405 | 100.00 | 5 | 0 | 257 | 274 | 1287 | 0 | 0 | 10 | 135/135 | 100.00 |
| synthetic-noise | 4 | 324/324 | 100.00 | 4 | 0 | 257 | 268 | 1029 | 0 | 0 | 6 | 102/102 | 100.00 |
| synthetic-perspective | 5 | 405/405 | 100.00 | 5 | 0 | 357 | 382 | 1786 | 0 | 0 | 11 | 143/143 | 100.00 |
| synthetic-print | 7 | 565/567 | 99.65 | 6 | 0 | 246 | 255 | 1720 | 2 | 0 | 10 | 180/182 | 98.90 |
| synthetic-rotated | 5 | 401/405 | 99.01 | 4 | 0 | 494 | 929 | 2470 | 4 | 0 | 11 | 135/139 | 97.12 |

### Emulator, classifier (the same 70 plus 8 photos)
| group (%s) | pictures | cells correct | %% | pictures all correct | no grid | mean ms | max ms | total ms | wrong flagged | wrong UNFLAGGED | right but flagged | printed digits read | digits % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| TOTAL | 78 | 6116/6318 | 96.80 | 62 | 2 | 243 | 530 | 18956 | 201 | 1 | 22 | 2006/2067 | 97.05 |
| all clean | 18 | 1458/1458 | 100.00 | 18 | 0 | 195 | 267 | 3509 | 0 | 0 | 0 | 494/494 | 100.00 |
| all clean / holdout | 9 | 729/729 | 100.00 | 9 | 0 | 196 | 267 | 1763 | 0 | 0 | 0 | 254/254 | 100.00 |
| all clean / holdout2 | 6 | 486/486 | 100.00 | 6 | 0 | 195 | 232 | 1167 | 0 | 0 | 0 | 148/148 | 100.00 |
| all clean / tune | 3 | 243/243 | 100.00 | 3 | 0 | 193 | 214 | 578 | 0 | 0 | 0 | 92/92 | 100.00 |
| all photos | 8 | 546/648 | 84.26 | 2 | 1 | 372 | 530 | 2974 | 102 | 0 | 9 | 142/162 | 87.65 |
| all photos / photos | 8 | 546/648 | 84.26 | 2 | 1 | 372 | 530 | 2974 | 102 | 0 | 9 | 142/162 | 87.65 |
| all synthetic | 52 | 4112/4212 | 97.63 | 42 | 1 | 240 | 372 | 12474 | 99 | 1 | 13 | 1370/1411 | 97.09 |
| all synthetic / holdout | 31 | 2424/2511 | 96.54 | 26 | 1 | 233 | 334 | 7229 | 86 | 1 | 8 | 811/842 | 96.32 |
| all synthetic / holdout2 | 9 | 718/729 | 98.49 | 5 | 0 | 265 | 372 | 2383 | 11 | 0 | 4 | 211/221 | 95.48 |
| all synthetic / tune | 12 | 970/972 | 99.79 | 11 | 0 | 238 | 341 | 2862 | 2 | 0 | 1 | 348/348 | 100.00 |
| clean | 18 | 1458/1458 | 100.00 | 18 | 0 | 195 | 267 | 3509 | 0 | 0 | 0 | 494/494 | 100.00 |
| photo-rotated-small | 2 | 74/162 | 45.68 | 0 | 1 | 438 | 530 | 876 | 88 | 0 | 2 | 20/40 | 50.00 |
| photo-straight | 6 | 472/486 | 97.12 | 2 | 0 | 350 | 405 | 2097 | 14 | 0 | 7 | 122/122 | 100.00 |
| synthetic-blur | 4 | 324/324 | 100.00 | 4 | 0 | 193 | 199 | 772 | 0 | 0 | 0 | 109/109 | 100.00 |
| synthetic-combo | 6 | 483/486 | 99.38 | 5 | 0 | 333 | 343 | 1996 | 3 | 0 | 3 | 165/168 | 98.21 |
| synthetic-harsh | 16 | 1207/1296 | 93.13 | 11 | 1 | 200 | 315 | 3200 | 88 | 1 | 5 | 403/433 | 93.07 |
| synthetic-light | 5 | 405/405 | 100.00 | 5 | 0 | 206 | 212 | 1029 | 0 | 0 | 0 | 135/135 | 100.00 |
| synthetic-noise | 4 | 323/324 | 99.69 | 3 | 0 | 213 | 224 | 853 | 1 | 0 | 0 | 101/102 | 99.02 |
| synthetic-perspective | 5 | 405/405 | 100.00 | 5 | 0 | 306 | 323 | 1528 | 0 | 0 | 0 | 143/143 | 100.00 |
| synthetic-print | 7 | 565/567 | 99.65 | 6 | 0 | 205 | 220 | 1437 | 2 | 0 | 0 | 180/182 | 98.90 |
| synthetic-rotated | 5 | 400/405 | 98.77 | 3 | 0 | 332 | 372 | 1659 | 5 | 0 | 5 | 134/139 | 96.40 |

Full per-picture tables: `results/desktop.txt`, `results/photos_desktop.txt`, `results/emulator.txt`.

## Digit method comparison
Same pipeline, only the last step differs. All 70 pictures.

| | Template matching (kept) | Softmax classifier |
|---|---|---|
| Cells correct, all | 5572/5670 (98.27%) | 5570/5670 (98.24%) |
| Pictures entirely correct | 62 | 60 |
| Clean | 1458/1458 | 1458/1458 |
| `holdout2` synthetic | 719/729, 5 of 9 pictures | 718/729, 5 of 9 pictures |
| Wrong and unflagged | 1 | 1 |
| Right but flagged | 137 | 13 |
| Mean ms, desktop | 260 | 221 |
| Mean ms, emulator | 294 | 234 |
| Needs | Glyph atlas | Glyph atlas, training script, weights file |

Accuracy is too close to separate on this few errors. **Template matching is kept because it is simpler**: no training step and no second data file. Its cost is about 40 to 60 ms per picture and more false alarms, roughly 2 cells per picture against 0.2. The classifier's low false-alarm count may also mean its probabilities are overconfident, but how many flags came from each rule was not measured. Worth another look once photos exist. Both stay in the code only so the comparison can be re-run.

## Story criteria
| Criterion | State |
|---|---|
| README with header, hypothesis, how to run, status, findings | Met |
| 10+ pictures with answers, including real photos, some rotated or unevenly lit | Met. 78 pictures: 18 clean, 52 synthetic, 8 real photos (2 rotated; light varies only within one daylight session) |
| Reads a file, finds the grid, splits, recognizes, fully offline | Met |
| 81-character string and unsure marking | Met |
| Per-picture and total report, desktop and emulator | Met, photos included |
| Decision recorded | Met: PROCEED |
| Follow-up story or brief update | Met: story 029 drafted |
| 95% on clean screenshots | Measured 100% (1458/1458), with the easy-case note above |
| 85% of cells on straight photos | Measured 97.12% (472/486) |
| 95% of printed digits on clean screenshots and straight photos | Measured 100% (494/494 and 122/122) |

## Decision
**PROCEED**, decided by the user on 2026-11-06, for straight-on pictures with a player correction step.

The bar set by the user was met: 100% of cells and 494/494 printed digits on clean screenshots; 97.12% of cells and 122/122 printed digits on straight photos.

Accepted and carried into the follow-up story:
- A printed digit lost to glare can read as an empty cell with no unsure mark. Seen on one synthetic picture, on no real photo. The correction step asks the player to compare the whole grid with the picture.
- Tilted photos are unreliable, and one found no grid, so the feature needs a clear no-grid path.
- The evidence is one booklet, one font, one phone and one daylight session, with no real-phone timing. The follow-up story requires that timing.

Follow-up story: `production/epics/sudoku-apprentice/story-029-picture-import-feature.md`. This prototype's code is not migrated; it is rewritten to production standards.

## Engine-doc check
`Image.load_png_from_buffer`, `load_jpg_from_buffer`, `load_webp_from_buffer`, `rotate_90`, `rotate_180`, `resize`, `get_region`, `blit_rect`, `create_from_data`, `Geometry2D.line_intersects_line`, `FontFile.load_dynamic_font` and `SubViewport.size_2d_override` are not listed in `docs/engine-reference/godot/`. They are checked by use on the installed Godot 4.7.2, not against an official 4.7 docs page.
