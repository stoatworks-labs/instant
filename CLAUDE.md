# instant

Instant film developing in front of you — an integral print, exposed by a Take and
developing over minutes — as an FFGL **effect** for Resolume Arena/Avenue. C++/GLSL,
CMake MODULE → universal `.bundle` (macOS) + Windows `.dll`. MIT.

Read `AGENTS.md` before changing a time constant, an activation energy, the stop,
the spread or the meter.

## Commands (CMake)
- Configure: `cmake -B build -DCMAKE_BUILD_TYPE=Release`
- Fast dev build: add `-DCMAKE_OSX_ARCHITECTURES=arm64`
- Universal (what ships): `cmake -B build-universal -DCMAKE_BUILD_TYPE=Release`
- Build: `cmake --build build --parallel`
- Install into Arena: `cmake --install build` — **not run from a session**, it writes
  into `~/Documents/Resolume Arena/Extra Effects`
- Render a frame offline: `./build/intest --out /tmp/f.png --size 1920x1080`
  (90 frames of the moving card at a synthetic 60 fps, then the last one; the first
  frame takes a print, so at the default 64x that is 96 film-seconds of development)
- Set anything by name: `--set "Film=2" --set "Temperature=0.3125" --set "Speed=0"`
  (0..1 for sliders, the element index for options; `--set "Take=1"` is one press
  before the first frame). Exact positions: Temperature 0.625 = 24 °C, 0.3125 = 14,
  0.9375 = 34; Speed 0 = 1x (honest), 0.75 = 64x; Interval 0.625 = 16 s.
- List parameters, kinds, defaults and ranges: `./build/intest --list`
- Other sources: `--source flat --level 0.5`, `--source white`, `--source black`
- The exact GLSL the plugin compiles: `./build/intest --dump-shaders DIR`
- Refit the activation energy: `python3 tools/arrhenius_fit.py` (`--check` compares
  it with `source/Model.h`)
- Refit the cyan and magenta activation energies to the cold green: `python3 tools/cast_fit.py`
  (`--check` likewise; they are fitted to the manufacturer's words, not a measurement)
- Footage through the real shaders — **`--pipe`**, raw RGBA frames in, raw RGBA frames
  out, with `--size WxH`, `--fps N` (frame n is clocked at n / fps) and an optional
  `--script` of `frame Parameter Name value` cues. A slider ramps linearly between
  cues; an option, a boolean and an integer STEP (they hold the last cue at or before
  the frame); an event fires on its cue frame only. A cue naming no parameter is refused
  with exit 2, a partial frame at the end of stdin ends the stream cleanly, a failed
  render or a closed stdout exits 1 (SIGPIPE is ignored, so `| head -c 1` is exit 1,
  not 141):
  `ffmpeg … -f rawvideo -pix_fmt rgba - | ./build/intest --pipe --size 1920x1080 --fps 30 [--script cues.txt] | ffmpeg …`

## Verify
- Everything: `tools/verify.sh` (bash; fresh universal build + the activation-energy
  fit + glslc + the reserved-word grep + every check at 320x180 AND 1280x720 + every
  check at 320x180 on the software renderer + eight physics checks again at 320x180 on
  Resolume's clock (`--host-clock ms --repeat 3`) + `--construct` alone + --pipe (with a
  once-against-thrice byte compare on the ms clock) + the sweep + the bundle and oxbow +
  the Arena presets; about 14 minutes on this Mac for v0.1.2, the build included)
- Each dye layer follows its first-order law with the stated tau: `./build/intest --develop`
- Cyan leads at 240 s; the balance then only moves toward neutral: `./build/intest --order`
- tau at 14 and 34 °C in each layer's own Arrhenius ratio: `./build/intest --arrhenius`
- A neutral grey after the stop is green cold, neutral at 24 °C, warm hot: `./build/intest --cast`
- Each row starts at distance / front speed: `./build/intest --front`
- The roller repeats at its circumference, whole-pixel and fractional: `./build/intest --roller`
- The print develops from the capture as the clip changes; a resize keeps it: `./build/intest --take`
- The camera's meter: `./build/intest --meter`
- The host's habits (v0.1.2): `--repeats` (every instant drawn 3 times = drawn once,
  in declared seconds and Resolume's voted ms; a stopped clock holds and a press takes
  within 8 draws), `--handover` (three voted hosts: the switch onto the host's clock is
  one ordinary frame, one take, the age exact), `--alpha` (a premultiplied soft edge
  exposes its coverage of light once; Mix; nothing outside the print), `--glstate` (a
  default and a dirty host's GL state survive InitGL, six draws and DeInitGL)
- `--repeat N` (any mode) draws every instant N times at one host time; `--host-clock ms|s`
  sends SetTime as Resolume does, from 88113.55 s, and leaves the unit to the vote (the
  wall clock paced with the frames by `SetWallClockForTest`). Default: declared seconds
  from 0. verify.sh runs develop, order, arrhenius, cast, front, roller, take and meter
  with `--host-clock ms --repeat 3` at 320x180
- `--construct`: the process's FIRST constructor under 1 ms with no log folder; InitGL
  makes it through a quoted path. Run it alone, in its own process
- The checks can fail: `./build/intest --negative` (nine); one perturbation verbosely:
  `./build/intest --perturb BITS --order` (bits in `Model.h`). The v0.1.2 checks have no
  bits: v0.1.1's code is their negative (AGENTS.md, "v0.1.2")
- Every check takes `--size WxH`. CI (`.github/workflows/ci.yml`) runs v0.1.1's nine
  and `--names` at 320x180 on its software renderer, plus the fits and the sweep; it
  does NOT run `--repeats`, `--handover`, `--alpha`, `--glstate`, `--construct`, the
  Resolume's-clock step or the Arena presets step. verify.sh is the only thing that does
- CI's renderer, on this Mac: `INTEST_RENDERER=software ./build/intest --take --size 320x180`
  (Apple's software renderer, what GitHub's macOS runner has; about 40x slower, and not
  bit-repeatable between draws: `--repeats` uses an absolute 2^-16 there, not ulps)
- No name over 16 characters, none duplicated, no trademark: `./build/intest --names`
- No dead controls: `python3 tools/sweep.py` (`--size WxH`, `--jobs N`)
- Render cost and the state held: `./build/intest --bench` (best of three; the GPU here is shared)
- What a host sees: `~/Projects/resolume/oxbow/build/oxbow probe build-universal/Instant.bundle`
- The Arena presets are current: verify.sh's "Arena presets" step runs the kit's
  `arena_presets.py build . --check` (kit path overridable with `ARENA_PRESETS_KIT`;
  skipped loudly without the backend checkout)

## Arena presets
- SW Instant (`presets/arena/Video Effects/SW Instant/`) has six, all Arena-only (there
  is no Preset control): Fresh Colour, Cold Room, Hot Day, Black and White, Vintage,
  Expired Pack. "Black and White" sets Film "Black & White": an ampersand can't go in
  Arena's preset file name. Ledger `IN01` (`arena_presets_embed(instant_core … IN01)`).
- Each sets all six look controls (Film, Exposure, Temperature, Expired, Spread, Dirty
  Roller). `keep`: Mode, Interval, Speed, Border, Mix, Opacity. Take is an event: no
  preset takes a print.
- **`presets/arena.json` is hand-written.** Edit it, then
  `python3 ~/Projects/infrastructure/stoatworks-backend/resolume-presets/arena_presets.py build <worktree>`
  for `presets/arena/**.xml`, compiled in by `cmake/ArenaPresets.cmake`. Commit both:
  the build only embeds the XML. Choices are by option NAME, looked up in
  `presets/arena-schema.json`.
- `presets/arena-schema.json` is `arena_presets.py harvest <worktree>` against a
  running Arena; redo it when a control changes. `check` and `shots` need Arena
  restarted on the new build.
- `source/ArenaPresets.{h,cpp}` and `cmake/ArenaPresets.cmake` are vendored by the
  kit's `sync.sh`; edit the master. The constructor calls `installBundled`, which
  writes only inside Arena/Avenue, once per process, and never deletes: keep preset
  names stable once shipped.

## Notes
- **The print is a process, not a grade.** Capture at the take → meter → each texel's
  dye and stop doses, accumulated every frame from the film-seconds after the reagent
  front arrived, each layer weighted by its own Arrhenius rate → per layer D = Dinf (1 − e^(−A_i/τ_i)),
  the opacifier O0 e^(−S/τop) → the white pigment through both. `Model.h` holds the
  numbers; the `kModel` GLSL library in `Shaders.cpp` holds the spread and the curve,
  after a constants block written from `Model.h` at assembly time.
- **Time is reduced in double on the CPU.** The age since the take, the take itself,
  the Arrhenius factors: all decided here. The shaders see the age at the frame's
  start and the frame's film-seconds, both relative to the take.
- **Speed scales film time; 1x is a real print** (ten minutes to the stop). The default
  64x brings a picture up in about a second and ends development 9.4 s after the take.
- **The print survives a resize by being resampled, not reallocated.** A reallocated
  `PassBuffer` is a cleared one. `--take` checks it.
- **Take is edge-triggered** on the value crossing 0.5. In Take mode the plugin is a
  viewfinder (the clip, untouched) until the first press; in Continuous mode the first
  frame takes, and so does a press.
- **Output alpha:** 1 over the print, 0 outside it at Border above 0 (colour 0 too, so
  straight and premultiplied readers agree); Mix fades to the source's alpha.
  Resolume's demo clips carry alpha, and an effect's input is PREMULTIPLIED: the capture
  divides by alpha, sRGB-decodes, then weights by alpha (no light from a transparent
  pixel). Decoding the premultiplied colour counts alpha twice and pulls the meter
  (v0.1.1 did; `--alpha` checks it).
- **Repeat draws:** Resolume draws every instant 2+ times at one SetTime. In
  `nowSeconds`, before the vote, a step under `kRepeatSeconds` (0.0005; raw units until
  the unit is known) moves nothing, for up to `kMaxRepeats` (8) in a row; more is a
  stopped clock. A repeat: dt 0, no take, no interval, no develop pass.
- **At the vote's hand-over, move the wall-clock times across** (`lastNow`, `lastTake`)
  by the host's own step; never step between the two clocks (that hit the 0.25 s clamp:
  16 film-s at 64x, and a second print in Continuous). The harness's declared seconds
  never meet the vote: use `--host-clock` or `--handover`.
- **`HostGLState` (`GLState.h`)** wraps InitGL, ProcessOpenGL and DeInitGL: the host's
  viewport, clear colour, blend/depth/cull/scissor, program, VAO, array and unpack
  buffers, framebuffers, unpack alignment and units 0-3 saved on entry and restored on
  every return; blend, depth, cull and scissor off, no unpack buffer, for the passes.
- **Never call `diag::init` from the constructor**: InitGL calls it, and the folder is
  made by mkdir(2), never a shell. The constructor must take microseconds, but it is not
  disk-free: inside Arena/Avenue the preset installer runs from the first constructor,
  and its logger calls `diag::init` itself.
- **`Perturb` bits and `Probe` are test hooks**, always 0 in the plugin.
- **Parameter names must be unique** — `--set` and the sweep find them by name. No
  "Polaroid" or "Instax" in any name or option: `--names` checks.
- `SetParamInfo` clamps a STANDARD default into 0..1 before `SetParamRange` can widen
  it, so every slider is 0..1 and `Controls.cpp` holds the units, with inverses. Options
  are mapped by index.
- Override `SetTextParameter` to return FF_SUCCESS for the About block, or no host can
  instantiate the plugin at all.
- `instant_core` is an OBJECT library, not STATIC — the plugin registers itself from a
  file-scope constructor nothing references by name.
- `FFGLScopedFBOBinding.h` is not in the umbrella header; include `<ffglex/FFGLScopedFBOBinding.h>`.
- macOS build must be universal. Verify with `lipo`, never the build log.
- GLSL 4.10 reserved words are not identifiers: `patch sample input output filter
  common active half layout flat packed` and the rest of s3.6; `verify.sh` greps the
  dumped shaders for them. MSVC has no `M_PI` and `far`/`near` are macros there.
- FFGL id is `IN01`, display name `SW Instant`.
- This repo is `~/Projects/resolume/instant`. It was built at `~/dev/instant`, outside
  `~/Projects`. The worktree guard keys on a session's starting directory; git there was
  run as `CLAUDE_WORKTREE_EXEMPT=1 git -C ~/dev/instant …`.

## Not done yet
- **In Resolume on macOS, only driven through REST**: v0.1.2 loaded in Arena 7.29, all
  six presets listed and recalled exactly (`arena_presets.py check`) and drawn as stills
  (`shots`), never checked moving. Everything numeric is measured offline on macOS
  against the real plugin class in a headless CGL context, plus an `oxbow` load. On
  Windows, v0.1.1 passed the fleet's Arena gate (7.27.1, win-lab, 9 of 9, 2026-09-25).
  v0.1.2 on Windows: Arena 7.27.1 on win-lab (Mesa llvmpipe) loaded it with every control as declared and listed and recalled all 6 presets exactly; the gate passed 9 checks and failed none (1 skipped).
- Seen on the synthetic card and on Resolume's bundled demo clips through `--pipe`;
  never on camera footage.
- No OpenFX port, no Preset control (the six presets are Arena-only).
  `StoatworksAbout.h` and `ATTRIBUTIONS.md` are generated by the backend's sync scripts:
  never edit them here.
- The user guide is `docs/USER-GUIDE.md` (the only copy anyone edits; the website builds
  the page and the PDF from it).

## Browser demo

`demo/` is the page at **instant-demo.stoatworks-labs.com**, deployed from
`wrangler.toml` (a Worker route over a proxied `AAAA 100::` DNS record, not a
custom domain) with `cf-run npx wrangler deploy` or by any push to main — no build
step; what is committed is what is served. `demo/vendor/` is copied in by
`~/Projects/infrastructure/stoatworks-backend/resolume-demo/sync.sh instant` and is not
a place to edit.
- **A shader or constant change in the plugin: `python3 demo/tools/sync_shaders.py`**
  (splices Shaders.cpp's strings, the text `constants()` writes, Model.h's constants and
  the Controls lists into `demo/plugin.js`), then
  `python3 demo/tools/check_shaders.py --dump DIR` after `intest --dump-shaders DIR`
  (verify.sh does both). Never hand-edit the generated block.
- The page's CPU half (Controls.cpp's laws and layout, the clock, take, buffers and
  uniforms of `ProcessOpenGL`) is a **hand port**; change it by hand with the C++. Only a
  reader checks it. The defaults are hand-copied from `Instant::Instant()` too. v0.1.2's
  repeat guard and hand-over are not ported (the page declares its clock and draws once,
  so neither arises; a Take on a paused page fires at once, where the plugin on a
  stopped host clock waits up to 8 draws).
- Verify a deploy **by content**:
  `curl -s 'https://instant-demo.stoatworks-labs.com/?cb=1' | grep -o '<title>[^<]*'`.

## Diagnostics

`source/Diag.{h,cpp}` — log file only, no crash handler (this runs inside Resolume).
The log starts at InitGL (`diag::init`, the folder made with mkdir(2)), never from the
constructor's own code; inside Arena/Avenue the preset installer's line, from the first
constructor, can open it first.

    ~/Library/Logs/instant/instant.YYYY-MM-DD.log        (macOS)
    %LOCALAPPDATA%\instant\logs\instant.YYYY-MM-DD.log   (Windows)
