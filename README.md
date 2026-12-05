# instant

> **AI-assisted project.** This codebase was created with [Claude](https://claude.com/claude-code)
> (Anthropic), directed and reviewed by a human author. In Resolume on macOS it's only been
> driven through Arena's REST API: v0.1.2 loads in Arena 7.29, and its six presets are listed,
> recalled exactly and drawn there as stills on a test picture, never watched moving. On the
> Mac it's also been loaded by [oxbow](https://github.com/stoatworks-labs/oxbow), which is a
> real FFGL host but isn't Resolume. On Windows v0.1.1 loads and renders in Resolume Arena on
> software rendering; v0.1.2 on Windows: Arena 7.27.1 on win-lab (Mesa llvmpipe) loaded it with every control as declared and listed and recalled all 6 presets exactly; the gate passed 9 checks and failed none (1 skipped).
> Everything else is measured by an offline harness that drives the real plugin class in a
> headless GL context on a synthetic clock and reads each claim back out of the picture,
> with nine negative controls to prove each check can fail. The details are under
> [Status](#status).

Instant film developing in front of you, as an FFGL effect for
[Resolume](https://resolume.com) Arena and Avenue. A Take exposes an integral print from
the clip, and it comes up over minutes the way the real thing does. Shaking the laptop
won't help, but then it never helped the real ones either.

![Resolume's demo clip IntoTheGlow as three moments of one print: a dark green-grey frame with the picture just showing through, the same print pale and blue a second later, and the finished print warm and dense](docs/hero.png)

<sub>One print, rendered by `intest --pipe`, the offline harness, rather than captured
from Resolume: Resolume's bundled demo clip at the defaults, half a second, two seconds
and eleven seconds after the take, at 64x.</sub>

<!-- downloads:start -->

## Download

**[v0.1.2](https://github.com/stoatworks-labs/instant/releases/tag/v0.1.2)** — prebuilt for macOS and Windows. Pick your platform:

<details>
<summary><b>macOS</b> — Universal (Apple Silicon + Intel)</summary>

| Build | Download | Size |
| --- | --- | --- |
| Universal (Apple Silicon + Intel) · .dmg disk image | [`instant-0.1.2-macos-universal.dmg`](https://github.com/stoatworks-labs/instant/releases/download/v0.1.2/instant-0.1.2-macos-universal.dmg) | 264 KB |
| Universal (Apple Silicon + Intel) · .zip archive | [`instant-macos-universal.zip`](https://github.com/stoatworks-labs/instant/releases/latest/download/instant-macos-universal.zip) | 216 KB |

</details>

<details>
<summary><b>Windows</b> — x64</summary>

| Build | Download | Size |
| --- | --- | --- |
| x64 · .exe installer | [`instant-0.1.2-windows-x86_64-setup.exe`](https://github.com/stoatworks-labs/instant/releases/download/v0.1.2/instant-0.1.2-windows-x86_64-setup.exe) | 270 KB |
| x64 · .zip archive | [`instant-windows-x86_64.zip`](https://github.com/stoatworks-labs/instant/releases/latest/download/instant-windows-x86_64.zip) | 141 KB |

</details>

All builds, checksums and release notes: [github.com/stoatworks-labs/instant/releases](https://github.com/stoatworks-labs/instant/releases).

macOS builds are signed and notarised and open normally. The Windows builds are unsigned, so SmartScreen warns once.

<!-- downloads:end -->

## Video

[![Instant: instant film developing in front of you, for Resolume](docs/video-thumb.png)](https://www.youtube.com/watch?v=nUx-UvWsWgQ)

Every beat runs in real time at the Speed its caption gives: 64x (the default), 1x (real
time, for seven seconds), 128x and 256x. A real print takes about ten minutes, which is why
most of the video is sped up.

## The one idea

An integral instant print (the kind a Polaroid SX-70 or 600 camera spits out) is
exposed through its front, and then it develops in the open, in the order the
chemistry sets. The camera's rollers burst a reagent pod in the print's thick bottom
border and spread it up the frame. Dye developers migrate from the negative's three
layers to the image layer, each at its own rate, under a dark opacifier that shields
the negative until a timing layer drops the pH, which also ends development.

So the picture comes up out of a dark green-grey, pale and blue-cyan at first, and
warms to full colour as the slower magenta and yellow dyes turn up. The plugin runs
that process on the clip's frame, stage by stage, on the host's clock.

## What falls out

None of this is painted on. Each one is a stage of the print doing what it does:

- **The picture arrives blue-cyan and warms.** Each dye layer approaches its final
  density first-order, cyan with a time constant of 70 s, magenta 120 s, yellow
  200 s (the harness fits each one back out of a flat patch without knowing the
  asymptote). Four minutes in, a neutral grey reads density R 0.68, G 0.61, B 0.52.
- **The dark green-grey start** is the opacifier, clearing with its own time constant.
- **Temperature changes the picture, not only the speed.** Every rate follows the
  Arrhenius law, and each dye layer has its own activation energy. The timing layer
  that ends development speeds up less than the dyes do, so cold film stops short
  (pale, low in contrast and **green**, because magenta slows the most and gets cut
  shortest) and hot film finishes, with the slow yellow overshooting: warm, yellow-red.
  That's what the manufacturer's support page says about cold and hot prints.
- **The print develops bottom-first**, from the pod edge, at the front's speed. The
  harness measures it row by row, but your eye can't see it at any `Speed`, because the
  front crosses the frame in one film-second and the picture takes a minute to come through.
- **A short spread leaves the top corners dark**, where no reagent got to. `Uneven`
  runs in lanes, and with `Expired` the paste doesn't reach as far and the dyes fade
  towards pink.
- **A dirty roller repeats its mark** at exactly its circumference.
- **The camera meters.** An averaging meter brings the frame's mean to mid grey at the
  take, within a camera's range; `Exposure` is the lighten/darken wheel on top.

### The honest limit

Most of the chemistry's numbers are assumptions, and the plugin says so beside each
one. The yellow layer's activation energy is fitted from ILFORD's chart for
black-and-white silver development, and using it for dye development is an assumption
in itself. **The cyan and magenta layers' (103.6 and 106.85 kJ/mol) are fitted to the
manufacturer's description of a cold print** (a green tint), not to any measurement,
since no published per-layer figure turned up. The timing layer's is taken as half the
chart's, with no source at all. The dye time constants, the stop and the opacifier are
chosen to land inside the manufacturer's stated 10–15 minutes and in the order the
process is known for. None of them was measured from a real print. Each dye only
absorbs its own channel, and the spread is a straight front with a stated reach rather
than a fluid.

## Controls

| Group | |
| --- | --- |
| **Film** | Film (Colour, Black & White, Vintage), Temperature (4–36 °C), Expired. |
| **Exposure** | Take (event), Mode (Take, Continuous), Interval (0.5–128 s), Exposure (±2 stops on the meter). |
| **Chemistry** | Spread (Full, Short, Uneven), Dirty Roller, Speed (1–256×). |
| **Print** | Border (full frame to the print in its frame), Mix. |

The defaults are colour film at 24 °C, fresh, with a full spread and a clean roller,
the print in its frame and a new print every 16 s, at **64×**. That brings a picture up
in about a second and ends development 9.4 s after the take. **1× is real time**: a
real print, ten minutes to the stop, so bring a flask. In Take mode the plugin shows the
clip until you press Take. Outside the print the output is transparent, so a print
floats over the layer below; set Border to 0 for the process full-frame.

## Presets in Resolume's preset menu

From v0.1.2, Resolume's own preset menu (the dropdown at the top of the effect's panel)
has six presets for SW Instant. Instant has no Preset control, so all six are
Arena-only. Each sets all six look controls, Film, Exposure, Temperature, Expired,
Spread and Dirty Roller, so recalling one replaces the last one's look completely:

- **Fresh Colour**: the default look. Colour film at 24 °C, fresh, Exposure 0, a full
  spread, a clean roller. Pick it to get back to the out-of-the-box print.
- **Cold Room**: the same at 14 °C. Development stops short: a paler print with a mild
  green cast, and it takes longer to stop.
- **Hot Day**: the same at 34 °C. Development finishes sooner, slightly warm.
- **Black and White**: Black & White film, otherwise the default look. It's called
  "Black and White" because an ampersand can't go in the name of Arena's preset file;
  it sets Film to Black & White.
- **Vintage**: Vintage film, otherwise the default look: slower dyes, a warm base
  stain, an older, paler print.
- **Expired Pack**: colour film, Expired 0.8 and a Short spread: the paste falls short,
  so the top corners stay dark, and the dyes fade towards pink.

`presets/arena.json` has the exact names and values; the
[user guide](docs/USER-GUIDE.md) says what each control does.

They leave Mode, Interval and Speed (your show's timing), Border (your framing), Mix
and Arena's own Opacity alone. Take is a momentary button, so no preset presses it: a
preset changes the look, it doesn't take a print. (The controls stay live after a
take, so the print on screen changes too, except that Temperature only acts while a
print develops.) Speed, Temperature and Interval together decide whether a Continuous
print finishes before the next replaces it: at 64x and the default 16 s Interval, film
colder than about 12.8 °C (Temperature below 0.275) doesn't stop in time. Cold Room, at
14 °C, stops at 15.1 s.

There's nothing to install: the first time Arena or Avenue loads Instant, it writes
them into `Documents/Resolume Arena/Presets/Video Effects/SW Instant/` (Avenue's own
folders in Avenue) before Resolume reads that folder. Loaded anywhere but Resolume, it
writes nothing. Instant only replaces a preset it wrote and you haven't changed: edit
one and yours stays, delete one and it stays gone. Delete the `SW Instant` folder to
get them all back, or set `STOATWORKS_ARENA_PRESETS=off` to stop it writing anything.

## Status

**v0.1.2, and still early days.** v0.1.0 and v0.1.1 came out on 25 September 2026;
v0.1.1 turned the cold print's cast from cyan to green, as the manufacturer describes
it, by giving each dye layer its own activation energy. v0.1.2 adds the presets above,
and:

- In Resolume a print no longer jumps ahead about 15 film-seconds a few frames after
  the effect loads, and Continuous mode no longer takes a second print a few frames
  after the first. On the frame Instant works out which unit Resolume's clock counts
  in, its step ran across its own wall clock and Resolume's and hit the quarter-second
  clamp; it now carries its held times across by Resolume's own step.
- The preview, the output and the thumbnails always show the same print, and one press
  of Take exposes exactly once, however many times Resolume draws a frame. A draw of a
  moment already drawn holds the clock: no development, no take, no interval. A press
  while Resolume's clock is stopped waits up to eight draws.
- Soft and half-transparent edges of keyed clips no longer print too dark, and no
  longer throw the camera's meter off for the whole print. Resolume hands an effect its
  frame premultiplied; the capture now unpremultiplies before the sRGB decode, then
  weights by alpha (the old code counted coverage twice). Opaque clips print exactly as
  before, bit for bit.
- Instant leaves Resolume's OpenGL state as it found it, on load, on every frame and on
  unload.
- Loading no longer runs a shell command (3.3 ms, and a quote in the path stopped the
  log). The log starts when the plugin first sets up its graphics.
- The cost of a frame is unchanged, except that a repeated draw skips the develop pass.

**macOS, v0.1.2 in Resolume Arena 7.29**: Resolume has only driven it through its REST
API. It loads, and every one of the six presets is listed under SW Instant and recalls
exactly the values `presets/arena.json` asks for, read back through the API. Each was
drawn there as a still on a test picture; none was watched moving, so a print
developing in Arena, and the fixes above, are proven by the harness, not in Resolume.

There's a [user guide](https://stoatworks-labs.com/software/instant/guide/)
([PDF](docs/USER-GUIDE.pdf)) and a [project page](https://stoatworks-labs.com/software/instant/).

### Measured offline, on macOS

`tools/verify.sh` passes on this Mac (M4 Max, macOS 26.4.1) against a fresh
universal Release build. It runs every check at **two rasters**, 320×180 and 1280×720,
and again at 320×180 on Apple's software renderer. From v0.1.2 it also runs eight of
the physics checks again at 320×180 the way Resolume clocks a plugin: SetTime in
milliseconds from where Arena's clock stood (about a day in), the unit left to the
plugin's vote, every instant drawn three times. In numbers:

| check | result |
| --- | --- |
| `--develop` | cyan, magenta, yellow τ **70.0000, 120.0004, 200.0016 s** against 70, 120, 200; every successive difference on its first-order line; black-and-white 90.0000 s; the opacifier 44.9997 s against 45 |
| `--order` | at 240 s density R 0.676 > G 0.607 > B 0.516, a blue-cyan print; the balance falls on all 46 steps after, to **3e-7** past the stop |
| `--arrhenius` | τ(14 °C) / τ(34 °C) for each dye at its own activation energy: cyan **16.8696** against 16.8695 at 103.6 kJ/mol, magenta **18.4332** against 18.4330 at 106.85, yellow **6.2871** against 6.2870 at 67.41; the opacifier 2.50736 against 2.50739 |
| `--cast` | a neutral grey after the stop, out of the picture: at 4, 6 and 12 °C **green**, G above R by 0.15, 0.15, 0.11 and above B by 0.18, 0.15, 0.06 in density (margin 0.02); at 24 °C neutral to **1e-7**; at 30, 34 and 36 °C **warm**, R above B by 0.022, 0.029, 0.031 (margin 0.02) |
| `--front` | every row began developing at distance / front speed to **4.5e-6 s** (tolerance 6.8e-5); the speed out of the picture 1.000001 image heights / s |
| `--roller` | whole-pixel (55 and 225 px): the print translates onto itself **exactly** one circumference on; fractional (56.25 and 226.25 px): mark centroids within 0.028 px of stated (bound 1/(8w) = 0.097) |
| `--take` | the print is identical whether or not the clip changes after the take; resized to 1.5× and back mid-development, the same to **2e-7** |
| `--meter` | two patch levels print the same to 6e-8, at the stated density of metered mid grey; one past the camera's +3 stops prints darker, as stated |
| `--repeats` | from v0.1.2: the moving card with a Take and a 1 s Interval, every instant drawn three times against once, in the harness's seconds and on Resolume's voted milliseconds: **0** of 360 draws differ (bound 2^-16), 3 takes against 3, the age equal after every instant; on a stopped clock 30 draws hold the print and a Take pressed among them takes within 8. v0.1.1 on Resolume's clock: 8 of 360 draws differed and it took 4 prints |
| `--handover` | from v0.1.2: three hosts whose unit is voted (Resolume's milliseconds from 88,113.55 s, seconds from there, milliseconds from 0), drawn once and three times: **one** take in Continuous and in Take mode, and the print's age after 120 frames right to 6.2e-11 film-seconds (tolerance 1e-6). v0.1.1: 2 takes in Continuous, the age off by −4.27 film-seconds, and by +14.9 and +15.2 in Take mode |
| `--alpha` | from v0.1.2: a keyed still with a half-transparent band prints density for density as the same still with that band opaque at half its light, **0** off (tolerance 5.9e-4); Mix 0 is the input, alpha and all; outside the print colour and alpha are 0. v0.1.1: the half band 0.475 off in density, and the opaque band 0.092 off through the meter |
| `--glstate` | from v0.1.2: a default host and a dirty one (a texture on each of eight units, unit 2 active, its own program, vertex array and array buffer, blend and scissor on) get every item back from InitGL, six draws and DeInitGL, and the dirty host's picture is the default host's. v0.1.1 left 14 and 44 items changed over the draws, and InitGL the array buffer and vertex array |
| `--construct` | from v0.1.2: the first constructor takes **16 µs** (bound 1 ms) and makes no log folder; InitGL makes it, through a path with a quote in it. v0.1.1: 3.3 ms, and no log under a quoted path |
| Resolume's clock | from v0.1.2: `--develop`, `--order`, `--arrhenius`, `--cast`, `--front`, `--roller`, `--take` and `--meter` pass again with `--host-clock ms --repeat 3` at 320×180. v0.1.1 failed 2 of 13 in `--develop` and 6 of 8 in `--arrhenius` |
| `--negative` | nine perturbed models — one τ for all layers, the front everywhere at once, no temperature law, cyan's τ × 1.1, the roller 2% large, a resize that clears, a capture that follows the clip, no meter, and v0.1.0's one activation energy for every dye (which prints the cold grey blue-cyan) — each **fails** its check |
| mutation | v0.1.0: one character of the shipped GLSL (`StopDose - dose.y` → `StopDose + dose.y`: development never stops) was caught by `--order` and `--meter`. v0.1.1: `dose.xyz` → `dose.xxz` in the print pass (magenta developing on cyan's dose) was caught by `--arrhenius` alone. Both reverted |
| `tools/sweep.py` | all **12** controls measurably change the picture (Take under Take mode) |
| shaders | all six stages, as the plugin assembles them, compile through `glslc`; no GLSL 4.10 reserved word as an identifier |
| activation energies | yellow's refits from the chart's 40 cells to the committed 67410 J/mol; cyan's and magenta's refit from the cold-green conditions to the committed 103600 and 106850 |
| `--pipe` | 2.5 frames in, exactly 2 out; an unknown cue refused; a closed stdout and a failed render exit 1; an option cue steps, an event cue fires on its frame; from v0.1.2, 30 frames drawn three times an instant on Resolume's millisecond clock are byte for byte the frames drawn once (v0.1.1 differed from byte 5735) |
| the bundle | universal (`x86_64 arm64`), exports `plugMain`, ad-hoc signs; `oxbow` reports `SW Instant` / `IN01` / `effect` and renders 120 frames through `plugMain` |
| Arena presets | from v0.1.2: the preset XML compiled in is what `presets/arena.json` says (the preset kit's `build . --check`) |

Render cost at the defaults, best of three runs of 60 frames after a warm-up,
`glFinish` both sides, on a GPU shared with other work: **0.060 ms** at 720p,
**0.175 ms** at 1080p, **0.668 ms** at 4K (v0.1.2, whose changes don't touch the cost
of a frame; v0.1.1 measured 0.09, 0.16 and 0.64, and v0.1.0 0.05, 0.07 and 0.37 on a
quieter GPU). A repeated draw of an instant skips the develop pass. State held across
frames: the capture and two development buffers, 40 bytes a texel since v0.1.1 (three
dye doses and the stop): **35 MB** at 720p, **79 MB** at 1080p, **316 MB** at 4K. macOS
figures only.

### In Resolume Arena, on Windows

On Windows, the v0.1.1 build loads, registers and renders in Resolume Arena 7.27.1 on
software rendering (win-lab, Mesa llvmpipe, no GPU), with all 18 host controls matching
what the plugin declares, in the fleet's Arena gate (9 of 9 checks, 2026-09-25). The
gate's picture is a still: eight controls read as moving the picture, Temperature and
Speed were inconclusive (Speed only acts while a print develops, and the gate's print is
finished 9.4 s after its take; Temperature read weakly live on v0.1.0's run, and the
gate's thumbnail served the bare clip on five grabs this time), and Mode and Interval
weren't measured, because they only act at the next take and the next print of a still
is the same print. Software rendering says nothing about a GPU or about speed.

v0.1.2 on Windows: Arena 7.27.1 on win-lab (Mesa llvmpipe) loaded it with every control as declared and listed and recalled all 6 presets exactly; the gate passed 9 checks and failed none (1 skipped).

### What filming the release video found

The video is rendered through `intest --pipe` over Resolume's demo clips, every beat in real
time at the Speed its caption gives. It found that **the reagent front can't be seen** at any
Speed (it crosses the frame in one film-second, and the picture takes a minute to come through
the opacifier: at 1× the bottom of a flat grey leads the top by a level or two, less than the
shine), so the video shows seven seconds of real time instead and makes no claim about the
front. It also measured the casts on a mid grey after the stop: 6 °C printed (119, 128, 139),
clearly blue-cyan, and 34 °C (117, 116, 112), only slightly warm. That cold cyan is what v0.1.1
changed. I haven't re-filmed the video, so its 6 °C beat (at 0:29) still shows v0.1.0's cyan,
and its caption says so.

### The cold print is green, since v0.1.1

The manufacturer's support page on temperature (read through the Internet Archive's copies of
2023-02 and 2026-04) says prints below 13 °C come out over-exposed, lacking colour contrast and
**with a green tint**, and above 28 °C colour prints take a yellow/red tint. v0.1.0 printed the
cold grey blue-cyan, because the build session only had the page through search summaries, and
they said cyan. v0.1.1 gives each dye layer its own activation energy, so the cold slows magenta
most, and the cold grey comes out green. Through the plugin, a flat mid grey at the defaults, printed at 256x,
after the stop, 8-bit:

| | v0.1.0 | v0.1.1 |
| --- | --- | --- |
| 4 °C | 124, 134, 146 | **151, 176, 146** |
| 6 °C | 123, 131, 142 | **143, 167, 142** |
| 14 °C | 121, 124, 129 | 124, 135, 129 |
| 24 °C | 120, 120, 119 | 120, 120, 119 |
| 34 °C | 120, 120, 116 | 120, 120, 116 |

The page gives no numbers and no published per-layer figure turned up, so the cyan and magenta
activation energies are **fitted to its words** (`tools/cast_fit.py`): at 6 °C red equals blue,
and the cast is as strong as v0.1.0's was. At 24 °C nothing changed.

### Not done

- **In Resolume on macOS it's only been driven through Arena's REST API** (above): it
  loads, and its presets list, recall and draw as stills. Everything in the table was
  compiled, rendered and measured offline against the real plugin class in a headless CGL
  context, plus an `oxbow` load. A print developing in Arena's own window, and the v0.1.2
  fixes in Resolume itself, are unwatched.
- I've only seen it on Resolume's bundled demo clips through `intest --pipe`, never on camera
  footage.
- `--cast` checks the hue of Temperature's casts on a neutral grey; how strong they are, and
  the casts Expired and Vintage produce, are judged by eye.
- No OpenFX port, and no Preset control: the six presets are only in Resolume's own menu.

## Browser demo

[instant-demo.stoatworks-labs.com](https://instant-demo.stoatworks-labs.com/) runs the
plugin's own capture, meter, develop, resample and print shaders in WebGL2, spliced in
from `source/Shaders.cpp` by `demo/tools/sync_shaders.py` with the constants block the
plugin writes from `Model.h`, and checked by `demo/tools/check_shaders.py` from
`tools/verify.sh` against what `intest --dump-shaders` says the plugin compiles. So the
camera's meter, the dye and stop doses and the print run on the GPU over the same float
buffers. Its CPU half (the clock and the film age, the take, the Arrhenius factors, the
print's layout and every control's law) is a hand port to JavaScript that only a reader
checks, and the page says so. Driven frame by frame against `intest --pipe --fps 60` on
the same input, it agrees to 1/255 on every pixel. Take is a button under the picture.
It only has generated clips, or your own image or video, which never leaves the page.
v0.1.2's capture fix for soft edges came across with the shaders; its repeat guard and
clock hand-over didn't, since the page keeps its own clock and draws each frame once, so
a Take on a paused page fires at once.

## Build

Needs CMake 3.15+, a C++17 compiler, and the FFGL SDK submodule.

```bash
git clone --recursive https://github.com/stoatworks-labs/instant
cd instant
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
cmake --install build     # into ~/Documents/Resolume Arena/Extra Effects
```

macOS builds are universal (Apple Silicon + Intel) by default; add
`-DCMAKE_OSX_ARCHITECTURES=arm64` for a faster dev build. Windows needs GLEW via vcpkg.

## Building and testing

The offline harness renders the real plugin class headlessly, on a synthetic 60 fps
clock:

```bash
./build/intest --out /tmp/frame.png --size 1920x1080   # the moving card
./build/intest --list                                  # every control, kind and default
./build/intest --develop --order --arrhenius           # each claim, measured
./build/intest --front --roller --take --meter
./build/intest --repeats --handover --alpha --glstate  # repeat draws, the clock switch, soft edges, GL state
./build/intest --develop --host-clock ms --repeat 3    # any check as Resolume clocks it
./build/intest --construct                             # alone: it times the first constructor
./build/intest --negative                              # and the checks can fail
./build/intest --bench                                 # 720p, 1080p, 4K, and the state held
python3 tools/sweep.py                                 # no control is silently dead
python3 tools/arrhenius_fit.py --check                 # the activation energy refits
tools/verify.sh                                        # all of it, on a fresh universal build
```

Every check takes `--size`; run it at 320×180 as well as the raster you care about.
Footage goes through the real shaders with `--pipe`, in the fleet's frame format:

```bash
ffmpeg -i in.mov -f rawvideo -pix_fmt rgba - \
  | ./build/intest --pipe --size 1920x1080 --fps 30 --script cues.txt \
  | ffmpeg -f rawvideo -pix_fmt rgba -s 1920x1080 -i - out.mov
```

The presets in Resolume's menu are written by hand in `presets/arena.json`.
`arena_presets.py build .`, from the fleet's preset kit
(stoatworks-backend/resolume-presets), turns that into the XML under
`presets/arena/`, which is committed and compiled into the plugin, and
`tools/verify.sh` checks it is current.

See [`CLAUDE.md`](CLAUDE.md) for the full command reference and
[`AGENTS.md`](AGENTS.md) for the model, where each number comes from, and the traps.

<!-- attributions:start -->
This project is built on other people's work — see [ATTRIBUTIONS.md](ATTRIBUTIONS.md).
<!-- attributions:end -->

## Licence

MIT — see [LICENSE](LICENSE).
