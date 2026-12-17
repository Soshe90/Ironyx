# Asset licences

Every non-code asset shipped inside the Ironyx binary, where it came
from, and what its licence requires of us.

This file is enforced, not decorative: `tool/check_asset_licenses.dart`
runs in CI and fails the build if the exercise catalogue gains a source
that is not listed here, an image without a licence, an image hotlinked
from a third-party server, or an image file that ships without a
provenance record. (Until 2026-09-20 it reported every image as
unreferenced when run on Windows, because it compared `\` paths with the
seed's `/` paths; fixed, and it now passes on both platforms.)

---

## Exercise catalogue and images

**Source:** [free-exercise-db](https://github.com/yuhonas/free-exercise-db)
(browsable at <https://yuhonas.github.io/free-exercise-db/>)

**Licence:** [The Unlicense](https://unlicense.org/) — public domain
dedication. No attribution required, no share-alike obligation, cleared
for commercial redistribution.

**Covers:** 335 of the 339 exercises in `assets/data/exercises_seed.json`
(seed version 28; every one of them carries a
`Public domain (Unlicense)` source record; the other four are ours, below) — their names, instructions,
muscle and equipment classifications — and all 670 images in
`assets/images/exercises/free_exercise_db/` (two per exercise).

**Modifications:** images are resized to 600px wide and re-encoded as
JPEG at quality 80 to keep the download reasonable. Instruction steps
that are blank upstream are dropped (the Clean had one). Since seed
version 28 the English steps are also edited by us
(`scripts/exercise_text_en.py`): typos, stock phrases and the closing step
of most exercises. Push Press, Side Plank and One-Arm Kettlebell Swings
have no steps upstream; theirs were written for this app. Movement patterns
(`horizontalPush`, `hipDominant`, …) are our own classification; upstream
has no equivalent field.

We attribute anyway, in this file and in each exercise's `sources` record,
because "public domain" is a claim worth being able to substantiate later.

**To reproduce:** `python3 scripts/build_exercise_seed.py`
(`--reuse-images` keeps the shipped images instead of re-encoding them).

---

## Exercises written for Ironyx

**Source:** this project (`sourceName: "ironyx"` in the seed).

**Licence:** ours. Name, muscle and equipment classification, and the
English and Arabic instructions were written for the app, not copied from
another catalogue, video or website. The Lean-In Lateral Raise (the name
in the owner's programme) leans away from the post, as its picture shows;
the owner confirmed that setup on 2026-11-05.

**Covers:** the exercises in `ORIGINALS` in `scripts/build_exercise_seed.py`:
Behind-the-Body Cable Curl, Lean-In Lateral Raise and Banded Hip Abduction
(added 2026-11-05, seed version 18), and Single-Leg Hack Squat (added
2026-12-02, seed version 26; pictures in seed version 27). They are movements that appear in
programmes users import but that free-exercise-db does not have.

**Images:** two frames (start and end) for each of the four, under
`assets/images/exercises/ironyx/`.

Each comes from a single two-frame image the project owner generated on
their own account and supplied on 2026-11-05 (the single-leg hack squat on
2026-12-02). The owner states that only
their own text and images went into them. The originals are kept,
unmodified and not bundled, in `docs/asset-sources/`:

| Original | Made with | Size | SHA-256 |
|---|---|---|---|
| `behind-the-body-cable-curl.png` | ChatGPT (OpenAI) | 1290 × 626 | `9c050f6520e7f29aa16590ba7790bdd8a53524895b45c8609d8ed35d50e95ec9` |
| `banded-hip-abduction.png` | ChatGPT (OpenAI) | 1290 × 643 | `d60d09e2a3e7881cb6e31d2b5508660573a040c3a110488a292e8fbb4daffc13` |
| `lean-in-lateral-raise.jpg` | Google Gemini | 1456 × 720 | `a4f08ffb441fc51ea1f8912ea1ef40b410b7b80a28239f110751efc4c16fbc01` |
| `single-leg-hack-squat.png` | ChatGPT (OpenAI), owner's statement | 1567 × 882 | `06e2ac4bbd3d879eb47462e5ba815eb51c8d4e4e67f6c51e92043b587debc178` |

The single-leg hack squat source is the copy pasted into a Claude Code
session; it carries no metadata, so the tool is the owner's statement
only. It is an infographic: besides the two frames it has a title, step
captions, muscle callouts, a green arrow, a form-cue box and a colour
legend. The script crops the two frames, erases the captions, callouts and
arrow (the two callouts over the machine rails are refilled along the
rails), and keeps the colour shading on the muscles. The shoes show a
brand logo, as drawn by the tool.

The Gemini file carries its C2PA content credentials, signed by Google:
"Created by Google Generative AI", an imperceptible SynthID watermark, and
five input images ("ingredients") from earlier steps. The owner says those
inputs were their own; the file itself does not show what they were. Kept
as a JPEG, exactly as supplied, so that record stays verifiable.

`scripts/prepare_owner_images.py` splits each into its two frames, removes
the English muscle labels and their leader lines (and, for the hip
abduction, an 8-pixel black border along the top; for the single-leg hack
squat, everything listed above), and pads each frame to
600 × 400 so the whole figure fits the app's 16:9 picture box. Every media
entry records the tool in its `license` (`"Generated by the Ironyx owner
with ChatGPT (OpenAI)"` or `"… with Google Gemini"`) and
`source: "scripts/prepare_owner_images.py"`.

OpenAI's Terms of Use have assigned ownership of output to the user and
allowed commercial use; that is from memory, because the terms page could
not be fetched on 2026-11-05. Google's generative AI terms were not checked
at all. **Open:** the owner should confirm both against the terms in force
when the images were made. Two limits apply
whatever the terms say: in some jurisdictions (the US among them) a purely
AI-generated image may not be protected by copyright, so we may not be able
to stop others copying it; and the terms do not promise the output
resembles no existing work.

The pictures are a reference only; the app's YouTube search is where users
are meant to check technique (owner, 2026-11-05). To regenerate, run
`python scripts/prepare_owner_images.py` (needs Pillow, NumPy and
opencv-python), then `python scripts/build_exercise_seed.py --reuse-images`.
Note that the seed builder raises `seedVersion` on every run.

---

## Exercise demonstration videos

48 exercises carry a YouTube link in their `media` list. These are links
only — no video data is copied into or redistributed with the app, and
following one opens YouTube. Linking is not redistribution, so no licence
is required or claimed.

---

## Audio

`assets/audio/` — three timer cues: `countdown.wav`, `transition.wav`,
`complete.wav`. **Synthesized for this project** by
`scripts/build_timer_cues.py` from plain sine tones (no samples, no sound
library, standard-library Python only), so they are ours outright with no
third-party licence. The script is deterministic: re-running it reproduces
the same bytes, which is what backs the "generated by us" claim. 16-bit
mono PCM, 44.1 kHz, about 10 KB, 29 KB and 58 KB.

If a cue is ever replaced with a recorded or third-party sound, record its
origin and licence here in the same change. `tool/check_asset_licenses.dart`
checks the exercise catalogue only — it does **not** look at audio, so
nothing enforces this. If the OS alert is ever used instead
(`SystemSound.play`, the fallback when a cue file cannot load), that sound
ships with the operating system, not with us.

---

## App icon, splash and brand artwork

`assets/branding/` (`liftanium-mark.svg`, `liftanium-icon-1024.png`,
`liftanium-icon-512.png`, `liftanium-icon-512-opaque.png`) and everything
derived from it: the Android launcher
icons (legacy PNGs, adaptive foreground/background/monochrome vectors), the
Android and iOS splash marks, the iOS `AppIcon` set, the notification small
icon and the web icons. `assets/branding/` is source material and is not
bundled as a Flutter asset.

**Provenance (the Liftanium mark, 2026-11-15):** a hexagon with an L cut
through it, in flat facet colours. The account holder chose it from three
concepts that an AI coding assistant (Claude) drew for this project at
their request. It is drawn by code, `scripts/build_app_icons.py`, which
holds its geometry and colours and writes every file listed above; no
image, font or template from elsewhere went into it. Whether a mark made
this way can be registered as a trademark has not been checked.

The Ironyx mark it replaced (removed 2026-11-15) had no recorded
provenance; it is no longer shipped.

---

## Fonts and icons

Material Icons and the Material Design font set ship with the Flutter SDK
under the [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0).
The `cupertino_icons` package (MIT) supplies the iOS icon font Flutter's
page transitions reference. Flutter surfaces both automatically in the
app's own licence page (the standard `showLicensePage` route), so no
additional attribution is owed.

**Barlow and Barlow Condensed** (`assets/fonts/`), © 2017 The Barlow Project
Authors, under the [SIL Open Font License 1.1](assets/fonts/OFL.txt). Taken
unmodified from `google/fonts` (`ofl/barlow`, `ofl/barlowcondensed`, version
1.408) on 2026-09-30. The OFL requires its text to accompany the fonts:
`main.dart` registers `assets/fonts/OFL.txt` with `LicenseRegistry`, so it
appears in Settings → About → Open-source licenses. The fonts are not sold on
their own and keep their names, as the licence asks.

| File | SHA-256 |
| --- | --- |
| `Barlow-Regular.ttf` | `95aa02c7c43096e0dd44d787ba6216864a67157e402adab59b35572e0c1577ea` |
| `Barlow-Medium.ttf` | `f8906f762cb73dca441da034bc363b2d8e2e68bc10d5c05e58717646c20cc4b4` |
| `Barlow-SemiBold.ttf` | `86577cb32f8abe3673db53ca0f4221e6856751a4f6730c867e00f720f8bb1fc5` |
| `Barlow-Bold.ttf` | `84e6a4d61e7c3e21f3c50ea6a4f7e5303a3467864c038be6ea3759bab8d547f9` |
| `BarlowCondensed-SemiBold.ttf` | `7b619d14bc2327509a9ef32b0890f709626f7ecc9ff61191c2a4314c5499d2d9` |
| `BarlowCondensed-Bold.ttf` | `e476562ec9c1e16cf16475895b511f08c804f438cc9a9f80a44ea50a0eeb5b65` |

Barlow has no Arabic glyphs; Arabic text falls back to the platform font.

---

## Previously shipped, now removed

Recorded because "we used to ship this" is the question that matters if it
is ever asked.

Until seed version 10 the catalogue included images scraped from
**liftmanual.com** (49 hotlinked at runtime, 28 bundled as PNGs) and
**mybodycreator** (1 bundled PNG), all with `"license": null`. A further
set of bundled PNGs carried no source record at all. None of it was ever
licensed for redistribution.

All of it was deleted in the seed version 11 rebuild — the files are gone
from `assets/`, not merely unreferenced — and the catalogue was rebuilt
from free-exercise-db. Nothing from either site remains in the repository
or in any build produced from it.
