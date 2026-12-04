# AGENTS.md — Instant

Onboarding for whoever (or whatever) picks this up next. `CLAUDE.md` is the short
command reference; this is the *why*. Read "What is actually verified" before you
tell anybody this works.

---

## What the plugin is

Instant film developing in front of you, as an FFGL 2.1 effect (`IN01`, shown as
`SW Instant`) for Resolume Arena and Avenue. C++17 + GLSL 4.10, CMake, universal
macOS `.bundle` and a Windows `.dll`. MIT, public at
[github.com/stoatworks-labs/instant](https://github.com/stoatworks-labs/instant), released
at v0.1.0 on 2026-09-25 with a user guide, a site page, a browser demo and a video (see
"The release, v0.1.0" at the end), and at **v0.1.1** the same evening: the cold cast turned
green, as the manufacturer describes it, by per-layer activation energies (see "v0.1.1:
the cold print goes green"). **v0.1.2**, built 2026-11-29, adds six Arena-native presets and the
fixes under "Resolume's habits, found for v0.1.2" in the traps (see "v0.1.2: one print an
instant" at the end). On macOS Resolume has only driven it through its REST API (Arena 7.29:
the presets listed, recalled and drawn as stills); v0.1.2 on Windows: Arena 7.27.1 on win-lab (Mesa llvmpipe) loaded it with every control as declared and listed and recalled all 6 presets exactly; the gate passed 9 checks and failed none (1 skipped).

Built 2026-09-25 in one session (tranche five, Allan's pick) from the fleet's
templates and `specs/SPEC-instant.md`: wetplate for the plugin shape, the Take event,
the harness, `--pipe`, verify and the negative controls; rebate for a photochemical
process with a characteristic curve; toner for a process with a direction and
rollers; photofinish for the resize trap; tinsel for `PassBuffer`, the sweep and CI.

---

## The one idea

**An integral instant print develops in the open, over minutes, and the picture
arrives in a known order.** Not a grade that fades in: the process, stage by stage.

| the stage | what comes out |
| --- | --- |
| a Take captures the clip's frame; the camera's averaging meter sets the exposure | **the print is of that moment**, and keeps developing from it whatever the clip does next |
| a positive curve: where silver develops, the dye developer is held back | **a positive print** with instant film's short latitude and soft highlights |
| a reagent front leaving the pod edge at a stated speed | **the print develops bottom-first**, by distance ÷ speed |
| each dye layer first-order, cyan fastest, yellow slowest | **pale and blue-cyan first, warming** as magenta and yellow arrive |
| an opacifier clearing with the timing layer | **a dark green-grey frame** that the picture comes up through |
| the timing layer's pH drop ending development, with its own lower activation energy; each dye layer's own activation energy, magenta's the highest | **cold film stops short: green, pale, low contrast; hot film finishes: warm** |
| too little paste, or paste dried with age | **dark corners** where the reagent never reached |
| dirt on a roller | **a mark repeating at the roller's circumference** |

### The pipeline, in order

1. **Capture** (at a Take only). The host frame as light, into an RGBA16F buffer: the
   host hands an effect its frame premultiplied, so (since v0.1.2) the capture divides
   by alpha, sRGB-decodes the straight colour, then weights it by alpha (no light from a
   transparent pixel). Bit-identical for an opaque pixel.
2. **Meter** (at a Take only). The capture's BT.709 luminance over the image window
   onto a 64 × 64 R32F grid, averaged to one texel by its mip chain. Gain
   = 0.18 / mean, clamped to −2..+3 stops; `Exposure` (±2 stops) rides on top.
3. **Develop** (every frame, per texel of the source raster). With A_i the dye doses
   (one per layer, since v0.1.1) and S the stop dose (seconds at 24 °C), in one RGBA32F texel:
   `overlap = the part of this frame's film-seconds after the front arrived at t0 = s / v`,
   `S += k_stop overlap`, `A_i += k_i overlap × (the fraction of it before S reached the stop)`,
   k = exp(−Ea / R (1/T − 1/Tref)), each layer at its own Ea. First-order development is then exact in A,
   whatever the temperature did, and the stop is exact to the partial frame.
4. **Print** (to the host). Layout (print, frame, square window, or full frame at
   Border 0); per layer `Dinf = Balance × depth × (Dmin + (Dmax − Dmin)(1 − c(log10 H)))`
   with rebate's softplus coverage curve; `D = Dinf (1 − e^(−A_i/τ_i))`;
   `O = O0 e^(−S/τop)`; reflectance `White × 10^(−(D + O))`, or the dark negative
   where the reagent never reached; the frame, a little texture and shine; sRGB; Mix.

`Balance_i = 1 / (1 − e^(−stop/τ_i))`, so a neutral grey comes out exactly neutral at
the stop at 24 °C — the film is balanced for a warm room, which is what makes the
cold and hot casts fall out rather than be painted on.

### What falls out, and what does not

- **The colour drift is not painted.** At 240 s a neutral grey reads density R 0.67,
  G 0.60, B 0.51 — a blue-cyan print — from the three time constants alone, and moves
  monotonically to neutral (3e-7) at the stop.
- **Cold and hot casts are not painted.** They are four activation energies: yellow's
  (fitted from a published chart), cyan's and magenta's (fitted to the manufacturer's
  words, see below) and the timing layer's (assumed half the chart's). At 6 °C
  development ends with cyan and yellow at 0.75 of their balanced density and magenta at
  0.53: green. At 34 °C all three finish and yellow over-reaches by 4%: warm. `--cast`
  checks the hue of both and the neutral between out of the picture; the rates are
  `--arrhenius`'s; the strength was judged by eye on the demo clips.
- **Not modelled:** spectral dye curves and unwanted absorptions (each dye absorbs only
  its channel), interimage effects, the negative's own grain (sub-pixel at video
  rasters), a real fluid spread (the front is a line moving at one speed, the reach a
  stated profile), the reagent trap at the top, flash, double exposure, the print
  going on developing after the pH drop (it does, slightly), fading over years, light
  fogging a print pulled from the camera early.

---

## The shape of the code

| File | What it is |
| --- | --- |
| `source/Model.h` | Every number, each marked as fitted, sourced or ASSUMED; the stocks; the `Perturb` and `Probe` hooks. |
| `tools/cast_fit.py` | The cyan and magenta activation energies, fitted to the manufacturer's cold green; `--check` for verify. |
| `source/Controls.{h,cpp}` | What a 0..1 slider means, with inverses; the print layout in millimetres; the Arrhenius factor. Exact positions land exactly in binary. |
| `source/Shaders.{h,cpp}` | A constants block written from `Model.h`, the `kModel` GLSL library (sRGB, hashing, the spread, the curve) and the five pass bodies, assembled at run time. |
| `source/PassBuffer.*` | tinsel's FFGLFBO with the leak fixed, plus wetplate's `Swap`. |
| `source/Instant.{h,cpp}` | The plugin: parameters, the clock, the take, buffers, the passes. From v0.1.2 the fleet's repeat guard (`kRepeatSeconds` 0.0005, `kMaxRepeats` 8) and the hand-over at the unit vote, both in `nowSeconds` / `ProcessOpenGL`; `SetWallClockForTest` paces the vote's wall clock for `--host-clock`. |
| `source/GLState.h` | `HostGLState` (v0.1.2): the host's GL state saved on entry to InitGL, ProcessOpenGL and DeInitGL and put back on every way out; blend, depth, cull and scissor off and no unpack buffer for the passes meanwhile. |
| `source/Diag.{h,cpp}` | A log file, for the shader that will not compile. From v0.1.2 `diag::init` runs from InitGL, never the constructor, and the folder is made with mkdir(2) per component, not a shell. |
| `source/ArenaPresets.{h,cpp}` | The fleet kit's preset installer, vendored: Resolume's preset folder, once per process, only inside Arena or Avenue. |
| `presets/arena.json` | The six Arena presets, written by hand (there is no Preset control to generate them from). |
| `presets/arena/` | The preset XML, built by the kit from `arena.json`, committed, compiled in by `cmake/ArenaPresets.cmake` (`arena_presets_embed(instant_core … IN01)`). |
| `tools/arrhenius_fit.py` | The ILFORD chart's rows and the least-squares fit of Ea; `--check` for verify. |
| `tools/intest/` | The offline harness: renders, measures, benchmarks, pipes, dumps shaders. |
| `tools/sweep.py` | No control is silently dead. |
| `tools/verify.sh` | All of it, at two rasters and on the software renderer, plus the release-time checks; from v0.1.2 also eight physics checks on Resolume's clock (`--host-clock ms --repeat 3`), `--construct` in its own process, a once-against-thrice byte compare in the pipe section, and the kit's "Arena presets" step. |

State held across frames: the capture (RGBA16F), two dose buffers (RGBA32F,
ping-pong, since v0.1.1: three dye doses and the stop) — 40 bytes a texel — and the
64 × 64 meter. The capture and the current
dose buffer are resampled, not reallocated, on a resize.

---

## Where the chemistry's numbers come from

Said plainly, because the brief asked for it and because most of them are choices.

| number | value | status |
| --- | --- | --- |
| yellow dye (and B&W image) activation energy | **67.41 kJ/mol** | **fitted** by `tools/arrhenius_fit.py` to 40 cells of ILFORD's film development time/temperature compensation chart (2002), standard error 0.62 kJ/mol. That chart is B&W silver development; using it for dye diffusion transfer is an **assumption**. |
| cyan, magenta dye activation energies | **103.6, 106.85 kJ/mol** | **fitted to a description** by `tools/cast_fit.py`: at 6 °C a mid grey comes out R = B (green, not cyan- or yellow-green) with a cast as strong as v0.1.0's (max − min of the balanced completions 0.2223). No published per-layer figure was found (2026-09-25). Rounded to 10 J/mol. |
| timing-layer activation energy | 33.7 kJ/mol | **assumed**: half the chart's figure (diffusion through a polymer, not a chemical step). No source. |
| dye τ at 24 °C (C, M, Y) | 70, 120, 200 s | **assumed**; ordered as the process is known to arrive (blue-cyan first, warming) and sized so the print is done in the 10–15 minutes Polaroid states for its colour film. |
| B&W τ; vintage τ | 90 s; 90, 170, 230 s | **assumed**. |
| opacifier τ | 45 s (stop-seconds) | **assumed**: the picture is unreadable for about a minute, readable by two. |
| the stop | 600 s | **assumed**: the short end of the stated 10–15 minutes. |
| reference temperature | 24 °C | a choice inside Polaroid's stated 13–28 °C working range. |
| front speed | 1 image height / s | **assumed**: a camera ejects a print in about a second. |
| roller circumference | 5/16 of the image height (24.7 mm of 79) | **assumed**; 5/16 so the whole-pixel and fractional cases are both easy to set up. |
| curve, Dmin/Dmax, latitude, opacifier colour, white, frame | Model.h | chosen by eye inside the published picture of instant film (short latitude, soft highlights); not measured. |
| meter | mid grey 0.18, −2..+3 stops | the target is the photographic mid grey; the range is **assumed**. |

The qualitative facts the temperature model is built against are Polaroid's support
article "How does temperature affect Polaroid film?", read through the Internet Archive
(copies of 2023-02 and 2026-04; the live page answers 403 to scripts): a working range of
13–28 °C; below it, photos emerge light and flat "with a green tint"; above it, colour
photos take a yellow/red tint. The build session had it only as quoted by search results,
which said *cyan*, and v0.1.0 shipped a blue-cyan cold print. v0.1.1 matches the page:
see "v0.1.1: the cold print goes green". The page gives no numbers; two of the four
activation energies are fitted to its words.

---

## Traps

Roughly in the order they will bite.

### ☠️ Resolume's demo clips are dark, and a print at a fixed exposure is nearly black

The first survey of the bundled clips through `--pipe` (Trinity, Enter5, the tank) came
out as black squares with faint lines: the clips are CG loops on black, and the film
was exposed at the clip's own levels. A camera meters. The meter (pass 1b) brings the
image window's mean linear luminance to mid grey at the take; the first range, +4
stops, then flattened the tank's mid-tones to white on a mostly-black frame, so it is
+3. `--meter` measures it and its negative control removes it.

### ☠️ A shader stage that is never dumped is never compiled by glslc

The meter was added after `--dump-shaders` was written, and verify said "all 5 shaders
compile" while the plugin compiled six. Nothing had checked the meter's GLSL outside
this Mac's driver. verify now fails unless exactly six stages are dumped.

### ☠️ A copied verify.sh checks the template's identity

The sed from wetplate renamed `Wetplate` but not `WT01`, and the first full verify
failed at the very last step: oxbow saw `IN01` where the script wanted `WT01`. The
bundle was right; the check was the template's. Grep for the template's id, not just
its name, after copying.

### ☠️ A tolerance whose comment lists a term the code leaves out

`--meter`'s clamped case failed by 1.1e-4 on the first run. The tolerance's comment
said the RGBA16F capture rounds a patch to 2^−11 relative and that the gain divides
it out only when the meter is in range — and then the code used the in-range
tolerance for the clamped case too. The term is now in the code: 2^−11 / ln 10 times
the curve's steepest slope, 3.4e-4. The measurement (1.1e-4) was not used to set it.

### ☠️ Transparent is colour 0 as well as alpha 0

The first print pass wrote the frame's colour with alpha 0 outside the print. A host
reading the output as premultiplied would add that colour over the layer below. The
colour outside is now 0 too, and the antialiased edge is premultiplied, so straight
and premultiplied readers agree.

### ☠️ The worktree guard keys on the session's starting directory

Every `git add` in `~/dev/instant` was refused as "a shared checkout" because the
session began in `stoatworks-backend`. This repo is new, private to the session and
outside `~/Projects`, so git ran as `CLAUDE_WORKTREE_EXEMPT=1 git -C ~/dev/instant …`.

### A clip's first frame is often black

In Continuous mode the first frame takes a print, and a clip that fades in from black
gives a black first print (the meter cannot lift black). The survey starts each clip
two seconds in; in a host the next print comes Interval seconds later. See Open
questions.

### The software renderer is forty times slower

Apple's software renderer (`INTEST_RENDERER=software`, what GitHub's macOS runners
have) took about five minutes of CPU for one 320×180 pass of every check at v0.1.1,
most of verify's eight minutes then. v0.1.2 adds four checks to that pass and a step on
Resolume's clock, and verify took about fourteen minutes, the fresh build included
(2026-11-29). Every check passes there with the tolerances unchanged, except that
`--repeats` needs an absolute bound there (below).

### Resolume's habits, found for v0.1.2

Each was a real defect, and each has a check that fails on v0.1.1's code (the old-code
runs are tabled under "v0.1.2: one print an instant"). None of the new checks has a
`Perturb` bit: v0.1.1's code is what shows each can fail.

**☠️ At the vote's hand-over, move the wall-clock times across; never step between the
two clocks.** Until the unit is voted (frame 4 on every host `--handover` runs), the
clock runs on the wall; the frame that settles it returns the host's time, whose origin
is anything (88,113.55 s on Arena 7.29 one minute after launch). v0.1.1 took
`now − lastNow` across the two clocks, hit the 0.25 s clamp — 16 film-seconds at 64× in
one frame — and in Continuous mode `now − lastTake` read as an Interval passed, so a
second print came a few frames after the first. Now `nowSeconds` sets `handover` and
`handoverStep`, the host's own step that the vote has just measured (a nominal frame if
it is over 0.25 s), and `ProcessOpenGL` shifts `lastNow` and `lastTake` by
`now − (lastNow + step)`, so the frame is one ordinary step. The harness's declared
seconds never meet the vote, which is why nothing caught it: anything about the vote
needs `--host-clock ms|s` (or `--handover`).

**Repeat draws hold the clock.** Resolume draws an instant two or more times at one
SetTime (preview, output, thumbnails). Until the unit was voted the clock ran on the
wall, which moves between those draws, so the preview and the output of one instant
were printed at different ages. The fleet's guard is in `nowSeconds`, before the vote:
a raw step under `kRepeatSeconds` (0.0005 s; in raw units until the unit is known,
where a repeat is exactly 0 in either) returns `lastNow` and sets `repeatDraw`, for up
to `kMaxRepeats` (8) in a row; more is a stopped clock and every draw counts again. A
repeat moves nothing: dt 0, no take, no interval, no `clockFrames`, and with no age
step the develop pass is skipped. So a Take pressed while the host clock is stopped
waits up to 8 draws (`--repeats`: pressed at draw 4 of a stopped run, taken at draw 8).
InitGL resets `lastRawTime` and `repeatRun`: the first draw on a fresh context is never
a repeat, or Continuous mode would not take.

**☠️ An effect's input is premultiplied: unpremultiply before an sRGB decode, or alpha
counts twice.** v0.1.1's capture was `srgbDecode( c.rgb ) * a` on a premultiplied `c`,
so a half-transparent pixel sent about a^2.4 of its light (0.7 in log10 H at a = ½),
and the averaging meter took that in, pulling the exposure of the whole print
(`--alpha` on the old code: the half band 0.475 off in density, the opaque band 0.092).
Now `srgbDecode( c.rgb / a ) * a`, 0 where a is 0; exact for an opaque pixel, so opaque
clips are bit-identical. The demo has it too (`sync_shaders.py`).

**☠️ Apple's software renderer is not bit-repeatable between draws.** `--repeats` first
allowed 4 ulp + 2^-24 between an instant drawn once and drawn three times, and failed on
CI's renderer: 2.7e-7 on 4 of 360 draws, once, about 9 ulp of a dark value. A
same-picture check across draws needs an absolute bound, not ulps: 2^-16 (1/256 of an
8-bit level), with the count of values not bit-equal printed beside it (0 on this Mac's
GPU, where verify's pipe step asks for equal bytes). A repeat that developed the print
moved it by 1.8e-3, over 100 times the bound.

**☠️ The constructor must take microseconds.** v0.1.1's constructor called
`diag::init`, which ran `mkdir -p '…'` through `std::system()`: 3.3 ms (`--construct`
on the old code: 3293 µs), and a quote in the path ended the shell's quoted word, so no
folder and no log. Arena 7.29 constructs one plugin on a thread while it deinitialises
another, and deletes the SDK's prototype mid-instantiateGL behind a slow constructor.
Now InitGL calls `diag::init` (under its `HostGLState`), and `createDirectories` is
mkdir(2) per component. **Don't write that the constructor touches no disk**: inside
Arena or Avenue the first constructor calls `installBundled`, which reads its ledger,
may write the preset folder, and logs through `presetLog`, which calls `diag::init`
itself so the line isn't lost. Outside Resolume it does nothing and logs nothing.
`--construct` times the process's FIRST `Instant`, so it runs alone in its own process
(verify gives it its own step).

**The host's GL state was left as the passes left it.** Every `ffglex::Scoped*` resets
to 0 on exit rather than restoring, so each frame left the host with no program, no
vertex array and unit 0 active; the print pass binds four units in interleaved scopes,
which only unwind right for two, so it left the capture on unit 1 and the host's input on
unit 2 and unit 0 unbound; `PassBuffer::Clear` (every take clears the doses) set the
clear colour to transparent black; InitGL's quad left no vertex array and no array
buffer. `--glstate` on the old code: 14 items changed over six draws on a default host,
44 on a dirty one, and InitGL left the array buffer and vertex array. **`HostGLState`
(`GLState.h`) wraps InitGL, ProcessOpenGL and DeInitGL**: viewport, clear colour,
blend, depth, cull and scissor, program, vertex array, array and unpack buffers, draw and
read framebuffers, unpack alignment, the active unit and units 0–3 are saved on entry and
put back on every way out, early failures included; for the passes blend, depth, cull
and scissor are off and no unpack buffer is bound.

### Inherited from the fleet, and all still true here

`ScopedFBOBinding` does not restore the viewport (`HostGLState` captures the host's
first, and it is put back before the print pass); every `ffglex::Scoped*` clears to 0 on
exit, so every `Ensure()`, the resize resample and the dose clears at a take happen
before anything binds a texture; `FFGLFBO::Release()` leaks the colour texture (`PassBuffer::Destroy()`
deletes it first); `SetParamInfo` clamps a STANDARD default into 0..1; the core is an
**OBJECT** library; `SetTextParameter` must return `FF_SUCCESS` for the About block;
the harness drives a synthetic clock; `nm | grep -q` fails under pipefail; an option's
range reads back 0..1; Resolume's clock overflows a float, so every time here is reduced
in double and the shaders see only the age at the frame's start and the frame's length,
relative to the take; a reallocated buffer is a cleared buffer; InitGL must not clear a
take pressed before the context existed (wetplate's sweep trap, kept); `--pipe` ignores
SIGPIPE so a closed stdout is exit 1; zsh has no `PIPESTATUS`, so verify is bash;
`packed` and the rest of GLSL 4.10's reserved words are not identifiers; no `M_PI`,
`far` or `near`.

---

## Would this hold on another rasteriser, at another raster?

One line per check. Every tolerance is derived, not fitted; every check ran at 320×180
and 1280×720 and at 320×180 on Apple's software renderer in `verify.sh` (`--construct`
takes no raster, and the step on Resolume's clock is 320×180 only). kU = 2^−24,
half a float ULP at 1. The density checks read the print pass's own densities through
the `Probe` hook (the same shader, returning before the presentation); `--order` reads
the picture.

**The density bound**, used throughout: a sample on frame n is good to
**Dinf (n + 24) kU** — n float adds to the dose (relative n kU, which through
1 − e^(−A/τ) moves D by at most Dinf n kU / e), exp's (3 + 2|x|) ULP (GLSL 4.10 §8.2),
and four roundings in the products; rounded up. The opacifier is good to
(8 + 4x + x n) 2 kU relative.

| check | what it measures | tolerance and where it comes from | raster dependence |
| --- | --- | --- | --- |
| `--develop` τ | τ per layer from ln(successive differences) against t: slope −1/τ whatever Dinf and t0 are | the slope's worst case, Σ \|w_j\| ε_j, with ε_j the two samples' density bounds over the difference; samples used only where ε ≤ 1% | none: a flat patch, one pixel at the centre |
| `--develop` law | every difference on the fitted line | its own ε plus the hat-matrix row times the ε's | none |
| `--develop` clock | film age = frame × Speed / 60 | 1e-9 × frames (double) | none |
| `--develop` opacifier | τop from ln O against t | the same, with the opacifier's relative bound | none |
| `--develop` B&W | the three channels are one image | the density bound at Dmax 2 | none |
| `--arrhenius` | τ(14 °C) / τ(34 °C) per layer, each against exp(Ea_i/R (1/T1 − 1/T2)) at its own Ea, and the opacifier | the ratio times the sum of the two fits' relative bounds | none |
| `--cast` | a neutral grey after the stop and ten opacifier τ, read from the picture's densities at --order's corner pixel: G below R and B in density by ≥ 0.02 at 4, 6, 12 °C; max − min ≤ tol at 24 °C; B − R ≥ 0.02 at 30, 34, 36 °C | the margin 0.02 is a statement of "visible" (4.7% reflectance, ~3 levels at mid grey), not fitted; plus 2× --order's per-channel tolerance and O0 e^−10 of opacifier residue | the pixel is at 1/10 of the frame from the bottom-left; the densities are flat-patch values, identical at 320×180, 1280×720 and on the software renderer to 1e-4 |
| `--order` lead | at 240 s the picture's densities R > G > B | coarse by design: the spec's claim as an inequality (margins ~0.07) | the pixel is at 1/10 of the frame from the bottom-left, whatever the raster |
| `--order` monotone, neutral | the balance (max − min channel density) never rises; at 640 s it is ≤ tol | 2× the density bound at Dmax + the encode's pow (32 kU / ln 10) + the shine's stated value at the pixel over the darkest channel; at the end plus the opacifier's stated residue (O0,R − O0,G) e^(−S/τop) | the shine is computed at the pixel from the stated band |
| `--front` | each row's start from its opacifier, t0 = age − S, against distance / speed | τop × the opacifier's bound + (n + 8) kU of the age (the arrival's rounding) = 6.8e-5 s | every row of the column, s measured in image heights at the pixel centre; the dose is linear in s, so a bilinear read at a texel centre is exact |
| `--roller` whole | D(s + C) = D(s) on every row, C = 5H/16 integral | 2× the density bound | run at the multiple of 16 at or below H (176, 720): the mark is computed in coordinates local to its centre, so every repeat is the same arithmetic on the same numbers — measured 0 |
| `--roller` fractional | each mark's centroid against s0 + kC; the spacing against C | **1 / (8w)** px per centroid: under exact area coverage each partial edge pixel's first moment is off by cov(1 − cov)/2 ≤ 1/8, and the edges err in opposite senses; + the reads Σ\|x − c\| 2 tol / mass; the spacing twice that + 0.01 | run at H (180) or H + 4 (724) so C ends in .25; w = 0.018 H is 3.2 px at 180 |
| `--take` capture | the print with the clip changing after the take = the print with it held | the density bound | none |
| `--take` resize | at 1.5× mid-development, against the unresized print interpolated in the row; after resizing back, pixel for pixel | the density bound + the resample's bilinear weight quantisation: 2^−9 of a row's dose step (1/(vH) s), times Dinf/τ_min, twice; 4 px clear of edges and the patch boundary | the dose is linear in s and the capture flat, so bilinear resampling is exact to the weights' precision on any hardware with ≥ 8-bit sub-texel weights |
| `--take` viewfinder | Take mode before a press: output = input | exact (a passthrough of a float texture read at texel centres) | none |
| `--meter` | two in-range levels print the same, at the stated density of 0.18 | the density bound ×2; for the stated value + 64 kU of Dmax for the curve's float evaluation | none: the meter reads a flat patch, and a mip chain of equal values averages exactly |
| `--meter` clamped | a level needing 6.3 stops prints as the stated curve at +3 | + the RGBA16F capture's 2^−11 / ln 10 in log H, times the curve's steepest slope | none |
| `--repeats` (v0.1.2) | two sessions side by side, instant for instant: the moving card at the defaults with a 1 s Interval and a Take at instant 37, 120 instants, drawn once against three times, under the declared seconds and under Resolume's voted ms (draws 2 ms apart on the wall); then a stopped clock, 30 draws at one host time | takes (3) and the age after every instant **exactly**, in double; every draw's picture within **2^−16 absolute** of the instant drawn once, the count not bit-equal beside it (the software renderer drifts ~9 ulp between draws; a developing repeat moved 1.8e-3); on the stopped clock the age exactly held, and a press taken within 8 draws | its own `--size`; the guard is on host time, not pixels |
| `--handover` (v0.1.2) | three voted hosts (ms from 88,113.55 s, s from there, ms from 0), drawn once and three times; Continuous, and Take mode with a press before frame 1; 120 frames at the defaults | one take each; the age at the last frame against 119 (Continuous) or 118 (Take) frames × 64 / 60 s to 1e-6 film-s: a double sum of host steps on numbers of 1e5 s, each good to a few 1e-11 s (measured 6.2e-11) | none: a flat patch; the claim is the clock's |
| `--alpha` (v0.1.2) | a keyed still in bands (transparent, alpha ½ premultiplied, opaque) against the same with the half band opaque at encode(decode(c) / 2); Mix 0 and 0.5; Border 1 outside the print | every band density for density within 2 × 2^−11 / ln 10 in log10 H (two RGBA16F captures and the meter's mean) times the curve's steepest slope and the largest balance, plus the density bound: 5.9e-4; Mix 0 exact; Mix 0.5 to 2.4e-7; outside, colour and alpha exactly 0 | the bands are thirds of the width at any raster |
| `--glstate` (v0.1.2) | a default host and a dirty one (a texture on each of eight units, unit 2 active, a program, a vertex array and an array buffer, blend and scissor on): InitGL, six draws at Mix 0.5 over the card with its lower half at alpha ½ (the first allocates and takes, the fourth is a press), DeInitGL | **exact**: every named item as handed over; the dirty host's picture the default host's | state restoration is API, not raster |
| `--construct` (v0.1.2) | the process's first constructor, with the log pointed at a missing path with a quote in it | under 1 ms (measured 16 µs; a shell's fork and exec is milliseconds); the folder not made by the constructor, and made, with the log in it, by InitGL | none (no picture); the process's first `Instant`, so alone |
| Resolume's clock (verify.sh, v0.1.2) | `--develop --order --arrhenius --cast --front --roller --take --meter` with `--host-clock ms --repeat 3` | each check's own tolerance, unchanged | 320×180 |

The tolerances are worst cases and generous: the τ fits agree with the stated τ to
about 1e-5 relative where they allow 3e-3, because the bound charges every sample the
full accumulation error. They still sit 30–50× inside what the negative controls
produce.

Deliberately NOT relied on: `pow(1, x) == 1`, `mix(a, b, 1) == b` (the print pass
returns early at Mix 1), exact cancellation (the balance check compares against a
tolerance, not zero), implicit derivatives, or the input texture's filter (the capture
uses `texelFetch`).

What might still differ on another rasteriser: the bilinear weight precision (bounded
above), the meter's mip averaging of a textured frame (exact only on a flat one), and
the lanes, texture and shine, which are hashed or analytic and so identical everywhere
but checked only by the sweep.

### The negative controls

`intest --negative` runs nine, and `--perturb BITS` runs any check verbosely against
one. Each perturbs the *plugin's* model — a `Perturb` bit the shipped plugin carries at
zero — never the harness's expectation. Measured at 320×180 and 1280×720:

| perturbation | what fails |
| --- | --- |
| one τ (magenta's) for every dye layer | `--order`, 4 of 4: at 240 s R 0.53 < G 0.53 < B 0.56 — yellow leads, not cyan; the balance rises on 18 of 46 steps; 3.1e-2 off neutral at the end |
| every point starts at t0 = 0 | `--front`, 2 of 2: every row reads t0 = 0 |
| temperature changes no rate | `--arrhenius`, 4 of 8: every ratio reads 1 against 6.287 and 2.507 |
| cyan's τ × 1.1 in the shader | `--develop`, 3 of 13: cyan 77.0 against 70 (tolerance 0.24); B&W 99 against 90; its channels disagree |
| the roller 2% larger than stated | `--roller`, 13 of 17 |
| a resize that clears the print | `--take`, 2 of 7: 0.73 off in density |
| a capture that follows the clip | `--take`, 5 of 7 |
| the camera's meter ignored | `--meter`, 3 of 3 |
| v0.1.0's one activation energy (67.41 kJ/mol) for every dye layer (bit 256) | `--cast`, 3 of 7: every cold case, e.g. 6 °C G above B by −0.090 (the print is blue-cyan, (119, 127, 138)); the reference and hot cases still pass, as they should (v0.1.0 was neutral at 24 °C and warm when hot) |

### The mutation

One character of the shipped GLSL, on a clean committed tree: in the develop pass,
`clamp( ( StopDose - dose.y ) / dStop, 0.0, 1.0 )` → `( StopDose + dose.y )` — a stop
that never comes, so the dye keeps moving after the timing layer has run out. Caught by
`--order` (2 of 4: the balance rose on 4 of 46 steps; 5.3e-3 off neutral past the stop,
against 1.3e-4) and `--meter` (1 of 3: 6.5e-3 off the stated density of mid grey).
`--develop` and `--arrhenius` did not catch it, correctly: they sample only before the
stop. Reverted with `git checkout source/Shaders.cpp`; the tree was clean before and
after. It shows a gap: no check measures the stop itself directly, only its
consequences.

**v0.1.1's mutation**, on the committed tree: in the print pass, `exp( -dose.xyz / tau )` →
`exp( -dose.xxz / tau )`, so magenta develops on CYAN's dose. Caught by `--arrhenius` alone
(magenta's ratio 16.870 against 18.433 at 106.85 kJ/mol, tolerance 0.56). `--develop`,
`--order`, `--meter` and `--take` run at 24 °C, where every dose is the same, and correctly
passed. **`--cast` passed too**, and that is a real limit of a hue check: cyan's activation energy
(103.6) is close to magenta's (106.85), so magenta on cyan's dose is still cut shortest in the
cold by its longer τ, and the grey is still green. `--cast` holds the direction of the casts;
`--arrhenius` holds the numbers. Reverted by restoring source/Shaders.cpp from git, clean before
and after.

---

## The browser demo

`demo/` is the page at **instant-demo.stoatworks-labs.com** (2026-09-25), on the fleet's
kit (`stoatworks-backend/resolume-demo`, vendored by its `sync.sh`; `instant` is in
that script's repo list, so `sync.sh --check` sees it).

**What is the plugin's.** Every GLSL string of `Shaders.cpp` — the version line, the
vertex body, `kModel` and the capture, meter, develop, resample and print bodies — is
spliced into `demo/plugin.js` by `demo/tools/sync_shaders.py`, tabs and comments
included, with `K_CONSTANTS`: the text `constants()` writes from Model.h at run time
(each `put` evaluated from Model.h, a float through binary32, printed with `%.9g`), plus
every Model.h constant, the stocks and the Controls lists. `demo/tools/check_shaders.py
--dump DIR` holds all of it to the C++ and compares every stage the page assembles with
what the plugin compiled (`intest --dump-shaders DIR`), byte for byte; `tools/verify.sh`
runs it. A shader change here means re-running the sync script, never an edit of the page.
The buffers are the plugin's (RGBA16F capture, RGBA32F dose ping-pong since v0.1.1,
64 × 64 R32F meter with its mip chain); the page refuses to start without `EXT_color_buffer_float` and
`OES_texture_float_linear`.

**One spelling is the page's.** `%.9g` prints `kFrontSpeed`, `kKnee` and `kMeterMaxGain` as
`1`, `6` and `8`, and GLSL ES 3.00 has no implicit int-to-float conversion: ANGLE refuses
`const float kKnee = 6;` ("cannot convert from 'const int' to 'const highp float'"). The
page compiles the exact text once per load and reports the verdict under the picture,
then compiles with lines of exactly the shape `const float kName = <integer>;` spelt
`.0`. Same floats; no other character changes. (A `%.9g` that always printed a decimal
point in `constants()` would make the exact text portable; not done here, it is a plugin
change.)

**What is a hand port, checked by nobody but a reader:** Controls.cpp (every law,
`PrintLayout`, `ArrheniusFactor`, `OptionIndex`), the defaults from `Instant::Instant()`,
and from `ProcessOpenGL` the clock (dt clamped to [0, 0.25 s], the nominal first frame),
the take (edge trigger, Continuous interval, the backward-clock rule), the film age in
double, the buffer ensures and clears, `rescale`, the crop, the stock arithmetic and
every uniform. Change one of those here and change the page by hand. **v0.1.2's repeat
guard and hand-over are not ported**: the page declares its own clock (no vote, so no
hand-over) and draws each frame once, so neither arises there. Harmless, except that a
Take on a paused page fires on the next rendered frame, where the plugin on a stopped
host clock waits up to 8 draws. The page's own header comment on the clock predates
both. v0.1.2's capture change (unpremultiply before the decode) is a shader change, so
it came across with `sync_shaders.py`.

**What differs, each said on the page:** Take is a button under the picture (the kit has
no event type); the clock is the kit's (no unit vote; a paused page renders dt = 0 frames,
so a paused print holds; Restart is a backward clock, so the interval restarts and the
print is kept; the kit caps a delta at 0.1 s); no About block; `Perturb` and `Probe` are
0; the meter's mip average is the browser's; the reagent front is modelled but cannot be
watched (it crosses in about a film-second under an opacifier that takes a minute).
Clips are the kit's generated ones (moving scene first), never Resolume's.

**Measured once (2026-09-25).** The page driven frame by frame at n / 60 from a fresh
instance (`window.__instantDemo.hooks`: `fresh()`, and `afterRender` to read the canvas
and the input inside the frame) on the Synthetic scene clip at 320x180, 120 frames,
against `intest --pipe --fps 60` on the same input frames read back from the page, with
the same values `--set`: at the defaults; at Vintage, 14 °C, Expired 0.5, Interval 1 s
(a second take at frame 60), Exposure 0.7, Uneven, Dirty Roller 1, 256×, Border 0.6, Mix
0.8; and in Take mode, Black & White, Short, 34 °C, 128×, Border 0, with Take pressed at
frames 10 and 70 (`--script`). Through ANGLE on Metal: 8, 16 and 0 channel values of 27.6
million differ, each by 1. Through SwiftShader: 22 518, 25 232 and 100 031, each by 1.
It can fail, but by count more than by size, because the print is smooth: Temperature
0.63 against 0.625 (24.16 against 24 °C) makes 1.1 million values differ, by 1; Exposure
0.51 against 0.5 makes 1.95 million differ, up to 2/255 (3 on SwiftShader). A Take on a
paused page moves the picture by a mean 13.4 levels, a Film change by 1.3, a resize from
960x540 to 1280x720 mid-print keeps it (mean 52.87 → 52.83, one resample, no take).
Driving trap: the kit redraws a paused page on every parameter change, so a set made after
`fresh()` renders a stray frame at the old clock and takes a print there; set everything,
let that frame render, then `fresh()`.

**Measured again for v0.1.1 (2026-09-25)**, the same driver extended: at the defaults (120
frames); at 6 °C and at 36 °C, 256×, 400 frames each (past the stop at 6 °C); Vintage cold
uneven as before; Take mode, Black & White, 6 °C. ANGLE on Metal: at most 1/255, 47 of 92.2
million values at 6 °C; SwiftShader: at most 1/255 on every case. The negative: the page at
6 °C against **v0.1.0's** `intest` (the shared activation energy) differs by up to 64/255 on
12.1 million values (the centre (177, 161, 185) against (162, 123, 185)), so the comparison
sees a port that kept one rate.

Deploy: `cf-run npx wrangler deploy` from the repo root, or push to main
(`.github/workflows/deploy.yml`). The host is a Worker **route** over a proxied
`AAAA 100::` record made through the API on 2026-09-25, not a custom domain: the zone
is at Cloudflare's limit of 100. Delete that record and the page goes dark while deploys
stay green. Verify by content:
`curl -s 'https://instant-demo.stoatworks-labs.com/?cb=1' | grep -o '<title>[^<]*'`.

## Decisions taken without asking

- **Time is the host's.** Film age accumulates the host clock's frame deltas (clamped
  to 0..0.25 s, the first frame 1/60) × Speed, in double. A paused host pauses the
  print; a real print would go on developing. Same contract as the fleet. From v0.1.2
  a repeat draw adds nothing, and the frame the unit is voted on steps by the host's
  own frame (see the traps).
- **Speed 1× is honest; the default is 64×.** At 64× the picture comes up in about a
  second and development ends 9.4 s after the take; with the default Interval of 16 s a
  finished print holds for six seconds before the next. Speed runs 1–256×, geometric.
- **Everything scales with Speed**, the front included: at 64× the spread is one frame.
  **The front is not visible at any Speed** (found filming the release video): it
  crosses the frame in one film-second and the opacifier clears over a minute, so on a
  flat grey at 1× the bottom leads the top by a level or two at most, less than the
  shine's own gradient. `--front` measures it; the video and guide do not claim it.
- **Default Mode is Continuous**, so dropping the effect on a clip does something. In
  Take mode the plugin is a viewfinder (the clip, untouched) until the first press —
  switching modes keeps the print that exists. A press in Continuous takes at once and
  restarts the interval.
- **The camera meters** (see the first trap). Averaging, linear, over the image window,
  at the take, −2..+3 stops; `Exposure` is the lighten/darken wheel, ±2 stops.
- **Controls stay live after the take.** Film, Exposure, Expired, Spread, Dirty Roller
  and Temperature change the developing print, though physically only Temperature
  could. A VJ tool whose sliders did nothing after a take would read as broken. The
  capture is the scene's light, so this is honest about what is stored.
- **Output alpha:** 1 over the print; outside it (Border > 0), colour and alpha 0, so a
  print floats over the layer below; Mix fades to the source's alpha. Resolume's demo
  clips carry alpha, and the host hands the frame over premultiplied: from v0.1.2 the
  capture unpremultiplies, decodes, then weights by alpha (v0.1.1 decoded the
  premultiplied colour and weighted again, counting coverage twice).
- **The state lives in the source frame's coordinates**, and the film coordinates are the
  current crop's. A Border change mid-development therefore moves the reagent front's
  geometry under a dose already accumulated — visible only in the first film-second or
  at a short spread's edge. A Border change is not a resize and resamples nothing.
- **Where the reagent never reached**, the negative shows: dark blue-black. Defect guides
  say the colour varies with the chemistry.
- **The dirty roller lightens**: a mark takes up to 60% of the dye, uneven along the
  roller, the same at every repeat (it is the same dirt).
- **No trademarks** in any name, option or on screen (`--names` checks). The README
  says what the process is.
- **Test hooks live in the shipped plugin** (the `Perturb` bits, `Probe` in the print
  pass), always zero.
- **The About block and ATTRIBUTIONS.md are generated** by the backend's sync-about and
  sync-attributions since registration (they were provisional hand copies before it).
- **No OpenFX port and no presets** for 0.1.0. (The user guide and the browser demo came
  with the release.) v0.1.2 adds six Arena-native presets in Resolume's own menu, but
  still no Preset control and no OpenFX port (see "Arena-native presets").

---

## What is actually verified, and what is assumed

### Verified by measurement, on an M4 Max running macOS 26.4.1 (2026-09-25)

Every number is `tools/verify.sh` against a fresh universal Release build, at 320×180
and 1280×720, and again at 320×180 on Apple's software renderer.

- **Develop.** Colour: cyan τ 70.0000, magenta 120.0004, yellow 200.0016 s against 70,
  120, 200 (tolerances 0.20, 0.52, 1.3 s); every difference on its first-order line;
  B&W 90.0000 against 90; opacifier 44.9997 against 45 (tolerance 3.5e-3).
- **Order.** At 240 s density R 0.676 > G 0.607 > B 0.516; the balance falls on every
  one of 46 steps to 3.0e-7 past the stop (tolerance 1.3e-4).
- **Arrhenius** (v0.1.1, per layer). τ(14 °C)/τ(34 °C) = 16.86959 for cyan against
  16.86948 at 103.6 kJ/mol, 18.43316 for magenta against 18.43303 at 106.85, 6.28714 for
  yellow against 6.28703 at 67.41 (1280×720; 320×180 within 1e-4); the opacifier 2.50736
  against 2.50739 at 33.7 kJ/mol.
- **Cast** (v0.1.1). A neutral grey after the stop, out of the picture: 4 °C G above R by
  0.1528 and above B by 0.1788 in density, 8-bit (148, 174, 143); 6 °C 0.1526 and 0.1526,
  (140, 165, 139); 12 °C 0.1088 and 0.0620; 24 °C off neutral by 9.6e-8 (tolerance 2.3e-4);
  30, 34, 36 °C R above B by 0.0216, 0.0291, 0.0314 (margin 0.02 each). The same at 320×180
  and on the software renderer. 30 °C is the tightest (1.08× the margin); the hot cast is
  v0.1.0's and small by construction.
- **Front.** Every row began at distance / speed to 4.1e-6 s (180 rows) and 4.5e-6 s
  (720 rows), tolerance 6.8e-5; the speed out of the picture 1.000001 image heights / s.
- **Roller.** Whole-pixel (55 and 225 px): D(s + C) = D(s) exactly on every row; marks at
  exactly their stated centres. Fractional (56.25 and 226.25 px): centroids within
  0.028 and 0.0009 px of stated (tolerance 0.097 and 0.245); periods 56.23/56.31 and
  226.249/226.252 px.
- **Take.** The viewfinder exact; the print from the capture identical (0) whether or
  not the clip changes; developing (cyan 0.18 → 0.60 → 0.99); resized to 1.5× and back
  mid-development, the same print to 2.3e-7 (tolerance 1.3e-5).
- **Meter.** sRGB 0.30 and 0.70 print the same to 6e-8, at the stated 0.68657; sRGB 0.03
  prints 1.60204 against the stated 1.60200 at the +3-stop limit.
- **Negative controls** all nine fail; **the mutations** are caught (above).
- **No dead controls**, all 12, with the four About buttons skipped.
- **Every shader** (six stages) compiles through `glslc` as the plugin assembles it; no
  reserved word as an identifier. **The activation energy** refits from the chart.
- **`--pipe`** gives exactly two frames for two and a half, refuses an unknown cue, exits
  1 on a closed stdout (`| head -c 1`) and on a failed render, steps an option cue and
  fires an event cue on its frame.
- **The bundle** is universal (`x86_64 arm64`), exports `_plugMain`, carries
  `com.stoatworks.ffgl.instant`, ad-hoc signs; `oxbow probe` reports `SW Instant` /
  `IN01` / `effect`, and `oxbow selftest` renders 120 frames through `plugMain`.
- **Render cost** at the defaults, best of three runs of 60 frames after a warm-up,
  `glFinish` both sides, on a shared GPU:

  | | ms/frame | % of a 60fps frame | state held |
  | --- | --- | --- | --- |
  | 1280×720 | 0.089 | 0.5% | 35 MB |
  | 1920×1080 | 0.164 | 1.0% | 79 MB |
  | 3840×2160 | 0.635 | 3.8% | 316 MB |

  v0.1.1, with the RGBA32F doses (v0.1.0: 0.051, 0.071, 0.374 ms and 21, 47, 190 MB, on a
  quieter GPU; how much of the rise is the wider buffers and how much the shared GPU was
  not separated).

  A take adds one capture pass and the meter's 64 × 64 pass and mip chain.

### Added for v0.1.2 (2026-11-29, same machine)

`tools/verify.sh` green, the oxbow step and the "Arena presets" step included, against a
fresh universal build; every check above still passes, at both rasters and on the
software renderer. The figures below are 320×180 runs on the GPU unless they say otherwise.

- **Repeats.** Drawn three times an instant against once, 120 instants, in declared
  seconds and on Resolume's voted ms: 0 of 360 draws beyond 2^−16, 0 values not
  bit-equal on this Mac's GPU, 3 takes each, the age equal after every instant (v0.1.1
  on Resolume's clock: 8 of 360 draws differed, 4 takes). A stopped clock held the age
  over 30 draws; a press at draw 4 took at draw 8. Passes on the software renderer under
  the absolute bound.
- **Handover.** On all three voted hosts the unit settles on frame 4; drawn once or
  three times, one take in Continuous and in Take mode, the age right to 6.2e-11
  film-s on the hosts with a day-old origin and 2e-14 from 0 (v0.1.1: 2 takes in
  Continuous, the age off by −4.27 film-s; Take mode off by +14.9 and +15.2).
- **Alpha.** The keyed still prints exactly as the opaque one at half the light: 0 off in
  every band (v0.1.1: 0.475 in the half band, 0.092 in the opaque one); Mix 0 exact, Mix
  0.5 to 3.0e-8; 34,692 pixels outside the print at colour and alpha 0.
- **GL state.** InitGL, six draws and DeInitGL leave nothing changed on either host, and
  the dirty host's picture is the default host's (v0.1.1: 14 and 44 changed over the
  draws; InitGL left the array buffer and vertex array).
- **Construct.** The first constructor 16 µs (v0.1.1: 3293 µs), no log folder; InitGL
  makes it through a path with a quote in it (v0.1.1: not made).
- **Resolume's clock.** `--develop`, `--order`, `--arrhenius`, `--cast`, `--front`,
  `--roller`, `--take` and `--meter` pass at 320×180 with `--host-clock ms --repeat 3`
  (v0.1.1: `--develop` 2 of 13 failed, the film clock 15 film-s out over 560 frames;
  `--arrhenius` 6 of 8).
- **Pipe.** 30 frames of a moving clip on the ms clock, drawn three times an instant, are
  byte for byte the frames drawn once (v0.1.1 differed from byte 5735).
- **Arena presets.** The compiled-in XML is what `presets/arena.json` says.
- **In Arena 7.29 on macOS**, through its REST API: the plugin loaded, all six presets
  are listed and each recalls exactly (`arena_presets.py check`), and each was drawn
  there as a still on a test picture (`arena_presets.py shots`, a contact sheet). None
  was checked moving.
- **Render cost** 0.060, 0.175 and 0.668 ms at 720p, 1080p and 4K, the same state held:
  unchanged in effect; a repeat draw skips the develop pass.
- **CI** (`.github/workflows/ci.yml`) is unchanged: it still runs v0.1.1's nine
  physics checks, `--names`, the two fits and the sweep, not `--repeats`, `--handover`,
  `--alpha`, `--glstate`, `--construct`, the step on Resolume's clock or the Arena
  presets step. Only verify.sh runs those.

### Assumed, or not done

- ☠️ **In Resolume on macOS, only driven through REST** (on Windows, see "The release,
  v0.1.0" and the v0.1.1 section). v0.1.2's presets were checked in Arena 7.29 (above);
  the hand-over, the repeat guard, the alpha fix, `HostGLState` and the quiet
  constructor are proven by the harness against what Arena does, not watched in Arena.
  Everything else was compiled, rendered and measured offline against the real plugin
  class in a headless CGL context, plus an `oxbow` load. How Resolume's clock behaves
  across a long session, what a paused composition does to a print, and how the
  controls present are untested.
- **Windows** builds in CI (first run green 2026-09-25) and passed the fleet's Arena gate on
  software rendering (v0.1.0 and v0.1.1); never run on a GPU.
  v0.1.2 on Windows: Arena 7.27.1 on win-lab (Mesa llvmpipe) loaded it with every control as declared and listed and recalled all 6 presets exactly; the gate passed 9 checks and failed none (1 skipped).
- **Seen on Resolume's bundled demo clips** (Trinity, Enter5, IntoTheGlow, the tank, Beat
  001) through `--pipe`, never on camera footage — skin, skies, a real scene metered by
  a real camera's rules.
- **The chemistry's numbers** are the table above: one fitted from a chart for a
  different process, the rest assumptions.
- **`--cast` measures the hue of Temperature's casts** on a neutral grey, not their strength
  (judged by eye), and nothing measures Expired, Vintage, the spread shapes, the texture or
  the shine — only the sweep says they change the picture.
- **Two activation energies are fitted to a description in words** (cyan's and magenta's, to
  the manufacturer's "green tint"), not to any measurement.
- **No check measures the stop time directly** (the mutation found that gap).
- **Not verified at 4K**, only benchmarked there.

---

## Open questions

- **Should the first print wait for a non-black frame?** A clip that fades in gives a
  black first print in Continuous mode. A meter reading under a threshold could defer
  the take a frame at a time.
- **Should controls other than Temperature freeze at the take?** Physically they would.
- **Is 64× the right default?** It suits a VJ set; a slow ambient piece wants 8–16×,
  (the spread's front is not visible even there; see Decisions).
- **A beat-synced Interval** (bars, from Resolume's transport) would suit live use better
  than seconds.
- **Should the unreached negative be dark?** The guides say it depends on the chemistry.
- **Real numbers.** A timed series of photographs of real prints developing at three
  temperatures would replace every assumption in the table with a measurement.

---

## Arena-native presets (v0.1.2)

Six presets in Resolume's own preset menu, written by the fleet kit
(`~/Projects/infrastructure/stoatworks-backend/resolume-presets/`). Every one sets all six
look controls, Film, Exposure, Temperature, Expired, Spread and Dirty Roller, so recalling
one fully replaces the last: Fresh Colour (the defaults' look: Colour, Exposure 0.5 = 0
stops, Temperature 0.625 = 24 °C, Expired 0, Full, Dirty Roller 0), Cold Room (the same at
0.3125 = 14 °C), Hot Day (0.9375 = 34 °C), **Black and White** (Film "Black & White"),
Vintage (Film Vintage) and Expired Pack (Colour, Expired 0.8, Spread Short). Ledger keyed
`IN01`.

- **"Black and White" is named with "and"** because an ampersand can't go in Arena's preset
  file name; its Film value is the option "Black & White". Say so wherever the presets are
  listed.
- **There is no Preset control, so every preset is Arena-only and `presets/arena.json` is
  written by hand.** Edit it, then run
  `python3 ~/Projects/infrastructure/stoatworks-backend/resolume-presets/arena_presets.py build <worktree>`,
  which writes `presets/arena/**.xml`. `cmake/ArenaPresets.cmake`
  (`arena_presets_embed(instant_core … IN01)`) compiles that in, so commit both: the build
  needs nothing but CMake. verify.sh's "Arena presets" step runs the kit's
  `build . --check` and fails if the XML is stale; it is skipped loudly when the kit is
  missing (`ARENA_PRESETS_KIT` overrides the path).
- **Choices are written by option NAME** ("Black & White", "Short"), looked up in
  `presets/arena-schema.json`'s stored values, never by position.
- **`keep` (no preset touches them):** Mode, Interval and Speed (show timing), Border
  (framing), Mix and Arena's Opacity. **Take** is an event (momentary), so no preset
  carries it: a preset changes the look, it never takes a print. The About block is text
  and buttons: never carried.
- **Speed, Temperature and Interval decide whether a Continuous print finishes** before the
  next replaces it: at 64× and the default 16 s Interval, colder than about 12.8 °C
  (Temperature below 0.275) does not stop in time; Cold Room, at 14 °C, stops at 15.1 s.
- **Against a running Arena:** `arena_presets.py harvest <worktree>` re-reads the control
  list into `presets/arena-schema.json` (redo it when a control changes); `check` and
  `shots` need Arena restarted on the new build, because it reads the preset folder once,
  at startup.
- **The install:** the constructor calls `installBundled` once per process, only inside
  Arena or Avenue. It replaces only a preset it wrote and the user hasn't edited, and never
  deletes one, so a renamed or dropped preset stays on users' disks: keep the names
  stable. `STOATWORKS_ARENA_PRESETS=off` stops it. `source/ArenaPresets.{h,cpp}` and
  `cmake/ArenaPresets.cmake` are vendored by the kit's `sync.sh`: fix the master, never
  here.
- In Arena 7.29 on macOS all six were listed, recalled exactly and drawn as stills, never
  watched moving.

---

## Siblings

- **wetplate** — the Take event, the harness, `--pipe`, verify, the negative controls.
- **rebate** — a photochemical process as a process; the softplus curve.
- **toner** — a process with a direction and rollers; `--pipe` with SIGPIPE ignored.
- **photofinish** — the resize-mid-run trap.
- **tinsel** — `PassBuffer`, `sweep.py`, and the fleet's trap list.
- **oxbow** — `oxbow probe` and `oxbow selftest` are what load this bundle as a host.

---

## The release, v0.1.0 (2026-09-25)

Moved from `~/dev/instant` to `~/Projects/resolume/instant`, public at
`stoatworks-labs/instant`, registered in the website's projects.json, the backend's
sync-about TARGETS and the attribution tables; the About block and ATTRIBUTIONS.md are
generated since. verify.sh green on the About build; CI green on GitHub (macOS physics on
the runner's software renderer, and the first Windows MSVC build, which compiled first time).

- **Arena (win-lab, 7.27.1, Mesa llvmpipe, no GPU): 9 of 9** in the fleet gate
  (`plugin-bench/arena/expect/instant.json`, 9f98ff8). 18 host controls match. Live: Opacity,
  Film, Temperature (weak, 1.49 on the ratio test), Expired, Exposure, Spread, Dirty Roller
  (weak, 1.31), Border, Mix. Speed inconclusive: it acts only while a print develops, and the
  gate's print is done 9.4 s after its take. Mode and Interval are marked `inert`: they act
  only at the next take, and the next print of a still is the same print.
- **Filming found the reagent front invisible** at any Speed (see Decisions). The video's
  1× beat is seven seconds of real time under the opacifier, then a ramp to 64× on the same
  print; no beat claims the front.
- **Measured casts** (mid grey through `--pipe` at 256×, after the stop, 8-bit sRGB):
  6 °C (119, 128, 139), 14 °C (117, 120, 125), 24 °C (117, 117, 116), 34 °C (117, 116, 112).
  The cold cast is clear; the hot one slight.
- **The temperature source, re-read**: the Polaroid support article (115012361067) through the
  Internet Archive (2023-02-01 and 2026-04-06 copies; the live page answers 403 to scripts)
  says below 13 °C prints come out "over-exposed, lacking color contrast and with a green
  tint", above 28 °C colour prints "a yellow/red tint". The model's cold cast was cyan. Left as
  it was at v0.1.0 and stated in the guide, README, ATTRIBUTIONS and derived.json; **v0.1.1
  changed it** (next section).
- **IntoTheGlow_02 flashes every half second**, so a take on it prints whichever phase it
  caught; the first video beat moved to Metalive's steady gold.

---

## v0.1.1: the cold print goes green (2026-09-25)

Allan's call, the same evening: make the model agree with the manufacturer's page, in the
model, not with a grade.

**What changed.** Each dye layer has its own activation energy and its own dose. The dose
buffers went RG32F → RGBA32F (cyan, magenta, yellow, stop); `KDye` is a vec3. Yellow keeps
the ILFORD fit (67.41 kJ/mol); **cyan 103.6 and magenta 106.85 kJ/mol** come from
`tools/cast_fit.py`, which solves two conditions at 6 °C (`kCastFitC`) on a mid grey:
red = blue (a green, not a cyan-green or a yellow-green), and a cast as strong as v0.1.0's
(max − min of the balanced completions, 0.2223). The timing layer is unchanged (half the chart's
figure), so the stop is where it was at every temperature. The black-and-white stock develops
its one image at the chart's figure (the process the chart is for), so its three channels stay
one image. Vintage takes the colour stock's per-layer figures with its own τ; its cast is not
checked. `Perturb` bit 256 restores v0.1.0's shared figure.

**Why these two and not magenta alone.** Raising only magenta's Ea makes G the highest channel
but leaves cyan nearly complete and yellow cut short, so R is low and B high: a teal, not a green.
Holding R = B needs cyan cut as far as yellow, and cyan's τ is the shortest (70 s), so cyan needs
a HIGHER Ea than yellow to be cut as much. That is why cyan's fitted figure (103.6) is close to
magenta's (106.85): most of magenta's extra deficit comes from its longer τ (120 s). Cold slows
magenta most (the highest Ea); the order of arrival at 24 °C is untouched (every factor is 1).

**No citable per-layer figure.** Searched 2026-09-25: the diffusion-transfer patents describe
the layers and the dye developers, not their temperature dependence; film reviews repeat the
green/blue-green cold cast qualitatively. So the two figures are a fit to words.

**Before and after**, through `--pipe`, the centre of a flat sRGB-128 clip at the defaults,
Speed 256×, frame 460 at 60 fps (after the stop at every temperature), 8-bit, v0.1.0 built
from its tag in scratch:

| | v0.1.0 | v0.1.1 |
| --- | --- | --- |
| 4 °C | 124, 134, 146 | 151, 176, 146 |
| 6 °C | 123, 131, 142 | 143, 167, 142 |
| 14 °C | 121, 124, 129 | 124, 135, 129 |
| 24 °C | 120, 120, 119 | 120, 120, 119 |
| 34 °C | 120, 120, 116 | 120, 120, 116 |
| 36 °C | 120, 120, 116 | 120, 120, 116 |

(The v0.1.0 section's (119, 128, 139) at 6 °C was a different pixel and input; same hue.) The
cold print is paler as well as green: at 4 °C magenta reaches 0.45 of its balanced density.
14 °C, inside the 13–28 °C working range, still carries a mild green-cyan cast (v0.1.0 had a
mild cyan one there); the page promises only that the film "works best" inside the range.

**The checks.** `--arrhenius` compares each layer with its own ratio. `--cast` is new (see
the rasteriser table); its negative control is bit 256. verify.sh and CI run both and
`cast_fit.py --check`. The mutation that `--cast` missed is recorded under "The mutation".

**The demo.** `sync_shaders.py` re-spliced the shaders and Model.h (the new
`kLayerActivation` and `kCastFitC` included); the hand port changed in three places
(RGBA32F doses in `ensure` and `rescale`, the per-layer `kDye` with the mono/bit-256 rule,
`KDye` set as a vec3) plus the telemetry line and the Temperature hint.
`check_shaders.py --dump` holds the page's GLSL and constants to the plugin's.

**Arena (win-lab, 7.27.1, Mesa llvmpipe): 9 of 9** with the v0.1.1 Windows zip from a
`release.yml` dispatch on the branch, before the tag, expectation unchanged. 18 controls match;
8 live; Temperature and Speed inconclusive (Temperature was weakly live on v0.1.0's run: the
gate's thumbnail served the bare clip on five grabs, and its verdicts move run to run); Mode and
Interval `inert`. No shader or error lines; Arena alive throughout.

---

## v0.1.2: one print an instant (2026-11-29)

The code commit's message ("One print an instant, …") is the authoritative list. What
changed, each a trap above ("Resolume's habits, found for v0.1.2"): the hand-over at the
unit vote, the repeat guard, the capture's unpremultiply, `HostGLState`, `diag::init` out
of the constructor (mkdir(2), no shell), and the six Arena-native presets. No OpenFX build.

**The harness.** `intest` gains `--repeats` (3 checks), `--handover` (6), `--alpha` (3),
`--glstate` (4) and `--construct` (1, alone in its process); two modes that apply to every
session, `--repeat N` (every instant drawn N times at one host time) and `--host-clock ms|s`
(SetTime in ms or s from 88,113.55 s, the unit left to the vote, the wall clock paced with
the frames through `SetWallClockForTest`, 2 ms a repeat draw); and the plugin's
`SetWallClockForTest` and `ClockScaleForTest` hooks. verify.sh: the four new rendered
checks join the physics lists at 320×180, 1280×720 and on the software renderer; a new
step re-runs develop, order, arrhenius, cast, front, roller, take and meter at 320×180 with
`--host-clock ms --repeat 3`; a construct step; the pipe section gains a once-against-
thrice byte compare on the ms clock; the kit's "Arena presets" step. CI is unchanged (see
"Added for v0.1.2").

**Old code against new**, every new check run against v0.1.1's source (scratchpad
`instant-sweep/`):

| check | v0.1.1 | v0.1.2 |
| --- | --- | --- |
| `--handover` (6) | 4 FAIL: Continuous 2 takes, age off −4.27 film-s; Take mode off +14.9 / +15.2 film-s (the ms-from-0 host passes: its two clocks agree) | 6 ok |
| `--repeats` (3) | FAIL on Resolume's clock: 8 of 360 draws differ, 4 takes not 3 | ok |
| `--alpha` (3) | FAIL: half-coverage density off 0.475 | ok |
| `--glstate` (4) | 3 FAIL: 14 / 44 items left changed over the draws; InitGL left the array buffer and vertex array | ok |
| `--construct` (1) | FAIL: 3293 µs, the quoted log path never made | ok, 16 µs |
| `--host-clock ms --repeat 3` | `--develop` 2 of 13 FAIL, `--arrhenius` 6 of 8 FAIL | ok |
| pipe, once against thrice, ms clock | differs from byte 5735 | identical |

**The Mac, in Arena 7.29**: the kit's `check` listed and recalled all six presets exactly
over REST, and `shots` drew each as a still on a test picture into a contact sheet. Never
watched moving. v0.1.2 on Windows: Arena 7.27.1 on win-lab (Mesa llvmpipe) loaded it with every control as declared and listed and recalled all 6 presets exactly; the gate passed 9 checks and failed none (1 skipped).

