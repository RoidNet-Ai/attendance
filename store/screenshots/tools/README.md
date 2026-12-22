# Store screenshot generator: Teacher Kit

This builds the store set from the app's own captures. No screen is ever drawn
here: each frame is a real PNG from `test/goldens` placed inside a frame with a
caption. If a capture is missing, the build stops and names the missing file.

`captures_commit` names the head the captures were verified at - the app code head,
not the commit that last edited these files. A commit that touches only the set
changes `captures_commit` and nothing else, gets no Check run of its own, and is
deliberately a different commit from the one the captures were taken at.

The current set on disk was drawn from captures at commit **b59817c**
(`captures: the rate tool with a result, the add-a-line editor, and the export
surface, both languages`). Re-run the build after the app changes; the frame
will change with the app rather than going stale.

## Files

| File | What it is |
|------|------------|
| `render.py` | Entry point. Finds the repo, points the Arabic face at the app's own fonts, builds every frame and the two graphics. |
| `set_config.py` | The set: app name and palette, and one line per frame - which capture, how far it is scrolled, and the caption in both languages. Edit this to change a frame. |
| `canvas2.py` | The frame itself: gradient, brand line, caption block, phone card, and the two store profiles (Apple 1290x2796, Play 1080x1920). Every number of the layout lives in `PROFILES`. |
| `framelib.py` | Palette maths, the SVG motif set, and the Arabic font-face block. |

## Run

Needs python3 and `google-chrome` on PATH (`CHROME=/path/to/chrome` to override).

```
cd store/screenshots/tools
python3 render.py                     # everything, into ./out
python3 render.py --langs ar          # one language
python3 render.py --profile play      # one store
python3 render.py --out /tmp/set      # somewhere else
python3 render.py --repo /path/to/repo
```

The repo root is found from the script's own path, so the usual checkout layout
works with no arguments. Captures come from `<repo>/test/goldens`, the Arabic
face from `<repo>/assets/fonts/almarai`.

## The frames

`set_config.py` holds the list. Each entry is:

```
("home", 0, "English caption", "التعليق العربي")
```

- first item: the capture name in `test/goldens` (the `_ar` file is picked
  automatically for Arabic)
- second: how far the capture is scrolled up inside the card, in logical pixels.
  Use it only when a frame should open on a block lower down the screen; a tuple
  gives separate values for English and Arabic when the two lay out differently
- then the two captions

Current App Store set (nine frames; Play carries the first eight at 1080x1920):

| # | Capture | English caption |
|---|---------|-----------------|
| 01 | home | The register takes minutes, the attendance rate is already worked out |
| 02 | plan | The week adds up before you commit to it |
| 03 | seating | The pair that must not sit together is flagged first |
| 04 | rubric | A mark that shows the sum behind it |
| 05 | calc | The rate, worked out while you mark |
| 06 | tools | Eight calculators, and no spreadsheet |
| 07 | add_line | Present, late, absent, excused, in one pass |
| 08 | export_screen | What the office asks for, exported in a tap |
| 09 | settings | Your records leave as a file you own |

## Rules the set follows

- One language per image; a frame never mixes Arabic and English.
- A caption states the app's promise and does not repeat a phrase printed on the
  card below it.
- Numbers on a card are the app's own example data, never invented.
- The phone card bleeds off the bottom of the frame; a card is never cut at its
  top edge, so a scrolled frame uses an offset that lands on a block boundary.

## Changing the app

When a capture changes, re-run the build; when a screen is added, add a line to
`set_config.py` and a matching capture test in `test/`. The generator has no
copy of the app's data and cannot invent a screen, which is what keeps the set
honest.

## Which renderer built the set on disk

The accepted set - frames 01-09 in both languages, plus search and feature - was
built from captures at **b59817c**. Frame 09 was re-shot on **2026-12-20** (the
class-record PDF row landed on Settings) with the renderer at that day's commit.

This matters because the renderer has moved since: re-running today's `render.py`
over frames 01-04 and 09 produces different pixels even though their captures are
byte-identical to the committed goldens. That difference is the renderer, not the
app. So re-shoot one frame at a time and commit only that frame; never run the
whole build over an accepted set, or the set gets restyled a frame at a time and
nobody notices until two stores are compared side by side.

`feature.png` is written to `graphics/<lang>/` and `search.png` to
`search-ads/<lang>/`. Neither is a store screenshot: `graphics/` is the folder
whose only uploadable file is the 1024x500 feature graphic, and the search asset
is a 1290x2796 phone frame, so it gets its own folder where no screenshot upload
looks for it. Both used to be written into `app-store/<lang>/`, which put a
second copy of the same asset in the repo and a phone-sized PNG in the folder
the App Store reads screenshots from.

## Goldens are not the shipped art

`test/goldens/*.png` are the capture tests' regression baselines, rendered on a
Linux runner. `render.py` reads the same PNGs as its input, but a golden refresh
(`flutter test --update-goldens`) is not a re-shoot: it moves the baseline, and
the frames still have to be re-rendered and looked at by eye afterwards. Linux
goldens also do not match a macOS runner, so never treat a golden comparison as
proof that the shipped art is current.
