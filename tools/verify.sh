#!/usr/bin/env bash
#
# Everything that can be checked without a host, in one go, in the order that
# fails fastest.
#
#   tools/verify.sh
#
# Each check answers a question none of the others can:
#
#   build         a FRESH universal Release build. Not the dev build: CMake
#                 latches the architecture list at the first target, so the
#                 only build worth measuring is one configured from nothing.
#   arrhenius     the committed activation energy is the least-squares fit of
#                 the published time/temperature chart tools/arrhenius_fit.py
#                 carries. Model.h holds the number; the script holds the data.
#                 And the cyan and magenta layers' own activation energies are
#                 tools/cast_fit.py's fit to the manufacturer's cold green tint.
#   shaders       does every shader compile, through a real GLSL compiler,
#                 before a host has to find out. The shaders are assembled at
#                 run time from one model library, so the text compiled here is
#                 what `intest --dump-shaders` writes: the exact strings the
#                 plugin hands the driver. Then a grep for every GLSL 4.10
#                 reserved word used as an identifier, because Apple's compiler
#                 and glslc accept some (`packed`) that Mesa refuses.
#   demo          the browser demo's copy of every shader, and of the constants
#                 it hands them, is still the plugin's, character for character,
#                 and every stage it assembles is what the plugin compiles
#                 (demo/tools/check_shaders.py --dump). Says nothing about the
#                 page's hand PORT of the CPU half; only a reader checks that.
#   physics       every harness check, at TWO rasters: 320x180, which is what
#                 CI renders at, and 1280x720 -- and then again at 320x180 on
#                 Apple's software renderer, which is CI's. Each is measured
#                 out of the picture:
#                   --develop    each dye layer's first-order law, its tau
#                   --order      cyan leads at 240 s; the balance goes to neutral
#                   --arrhenius  tau at 14 and 34 degC in each layer's Arrhenius ratio
#                   --cast       a grey after the stop: green cold, neutral at
#                                24 degC, warm hot
#                   --front      each row starts at distance / front speed
#                   --roller     the mark repeats at the circumference,
#                                whole-pixel and fractional
#                   --take       the print develops from the capture; a
#                                resize keeps it
#                   --meter      two levels print alike; past the range, darker
#                   --negative   every one of those FAILS on a perturbed model
#                   --repeats    every instant drawn 3 times is the print drawn
#                                once, and a Take exposes once; a stopped clock
#                   --handover   the frame the voted host clock takes over is one
#                                ordinary frame: no extra take, no age jump
#                   --alpha      a premultiplied soft edge exposes its coverage
#                                of light; Mix 0 is the input; no colour outside
#                   --glstate    the host's GL state survives InitGL, every draw
#                                and DeInitGL, on a clean host and a dirty one
#                 and the first eight again at 320x180 the way Resolume drives
#                 it: SetTime in milliseconds from 88113.55 s, the unit voted,
#                 and every instant drawn three times (--host-clock ms --repeat 3).
#   construct     the first constructor takes microseconds and touches no disk:
#                 the log folder is made by InitGL, with mkdir(2), not a shell.
#   pipe          the fleet's frame contract, plus what a closed stdout, an
#                 unknown cue, a stepped option and an event cue do, and the
#                 same take drawn once and three times per instant on
#                 Resolume's millisecond clock, byte for byte.
#   sweep         does every control change the picture. A GLSL uniform whose
#                 name does not match the C++ is ignored without a word.
#   bench         the render cost and the state held, for the record.
#   registration  does the bundle contain a plugin at all -- a file-scope
#                 CFFGLPluginInfo nothing names, which a linker may drop while
#                 still producing a bundle that loads and exports plugMain.
#   lipo          is the build really universal.
#   plist         does CFBundleExecutable name the binary that is on disk.
#   codesign      the exact command the release job runs, against a copy.
#   oxbow         a real FFGL host loads the bundle and reports the name, id
#                 and type it sees -- the name field is not null-terminated
#                 and a host truncates silently past 16 characters.
#
set -uo pipefail

cd "$(dirname "$0")/.."

# oxbow, the FFGL test host. It sits beside this repo's checkout -- and from
# a git worktree `..` is the worktrees folder, not Projects/resolume, so the
# main checkout is found through git's common dir as well. OXBOW names the
# binary outright.
OXBOW_REPO=""
for candidate in "../oxbow" \
                 "$(dirname "$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)")/../oxbow"; do
	if [ -d "$candidate/build" ]; then
		OXBOW_REPO="$candidate"
		break
	fi
done
OXBOW_REPO="${OXBOW_REPO:-../oxbow}"

BUILD="${BUILD:-build-universal}"
failures=0

step() { printf '\n\033[1m== %s\033[0m\n' "$1"; }
pass() { printf '   \033[32mok\033[0m   %s\n' "$1"; }
fail() { printf '   \033[31mFAIL\033[0m %s\n' "$1"; failures=$(( failures + 1 )); }

step "build (fresh universal Release, $BUILD)"
rm -rf "$BUILD"
if cmake -B "$BUILD" -DCMAKE_BUILD_TYPE=Release >/dev/null 2>&1 \
   && cmake --build "$BUILD" --parallel >/dev/null 2>&1; then
	pass "builds"
else
	fail "build failed -- run: cmake -B $BUILD -DCMAKE_BUILD_TYPE=Release && cmake --build $BUILD"
	exit 1
fi

INTEST="$BUILD/intest"

step "arrhenius fit"
if out=$(python3 tools/arrhenius_fit.py --check 2>&1); then
	pass "$out"
else
	fail "$out"
fi
if out=$(python3 tools/cast_fit.py --check 2>&1); then
	pass "$out"
else
	fail "$out"
fi

#---------------------------------------------------------------------------
# Every shader, through a real GLSL compiler.
#
# --target-env=opengl4.5 with -fauto-map-locations: glslc targets SPIR-V, which
# demands an explicit layout( location ) on every uniform and varying. Those are
# Vulkan rules and not GLSL ones, and without the flag every shader "fails" for
# reasons that have nothing to do with the code.
#
# glslc is optional -- `brew install shaderc` -- so a machine without it skips
# rather than fails. No shaders at all is a FAILURE: it means the dump broke.
#---------------------------------------------------------------------------
step "shaders"
dir="$( mktemp -d )"
"$INTEST" --dump-shaders "$dir" >/dev/null
if ! command -v glslc >/dev/null 2>&1; then
	printf '   skipped: glslc not installed (brew install shaderc)\n'
else
	n=0; bad=0
	for shader in "$dir"/*.vert "$dir"/*.frag; do
		[ -e "$shader" ] || continue
		n=$(( n + 1 ))
		if ! glslc --target-env=opengl4.5 -fauto-map-locations "$shader" -o /dev/null 2>"$dir/err"; then
			printf '   %s does not compile\n' "$( basename "$shader" )"
			sed "s|$dir/||; s|^|      |" "$dir/err"
			bad=$(( bad + 1 ))
		fi
	done
	# Every stage the plugin compiles: the vertex shader, capture, meter,
	# develop, resample and print. A pass left out of --dump-shaders would pass
	# glslc by never being handed to it (the meter was, once).
	if [ "$n" -ne 6 ]; then
		fail "$n shaders were dumped, not the plugin's 6"
	elif [ "$bad" -eq 0 ]; then
		pass "all $n shaders compile"
	else
		fail "$bad of $n shaders do not compile"
	fi
fi
# The GLSL 4.10 reserved words (s3.6 of the spec: keywords reserved for future
# use, plus the ones the fleet has been bitten by) as identifiers. Apple's
# compiler and glslc accept `packed`; Mesa's llvmpipe, which the Arena gate
# runs on, does not. Matched as whole words followed by something an
# identifier is followed by, on lines that are not comments.
reserved='common|partition|active|asm|class|union|enum|typedef|template|this|packed|resource|goto|inline|noinline|public|static|extern|external|interface|long|short|half|fixed|unsigned|superp|input|output|hvec2|hvec3|hvec4|fvec2|fvec3|fvec4|sampler3DRect|filter|sizeof|cast|namespace|using|row_major|patch|sample|subroutine'
hits=$( cat "$dir"/*.vert "$dir"/*.frag | sed 's|//.*||' | grep -nwE "($reserved)" | grep -vE '^\s*$' || true )
if [ -z "$hits" ]; then
	pass "no GLSL 4.10 reserved word used as an identifier"
else
	fail "a GLSL 4.10 reserved word appears in a shader:"
	printf '%s\n' "$hits" | sed 's/^/      /'
fi

#---------------------------------------------------------------------------
# The browser demo's copy of every shader, of the constants block constants()
# writes, and of the Model.h and Controls numbers, is the plugin's, character
# for character -- and each stage the page assembles is byte for byte the one
# the plugin compiled, dumped above. A drifted comment counts. A shader change
# here means `python3 demo/tools/sync_shaders.py`, never a hand edit of
# demo/plugin.js. It says nothing about the page's PORT of the CPU half; only a
# reader checks that.
#---------------------------------------------------------------------------
step "demo shaders"
if [ -f demo/tools/check_shaders.py ]; then
	if out=$(python3 demo/tools/check_shaders.py --dump "$dir" 2>&1); then
		pass "$( printf '%s\n' "$out" | tail -1 )"
	else
		fail "the demo's shaders or constants have drifted from source/ -- run: python3 demo/tools/sync_shaders.py"
		printf '%s\n' "$out" | tail -14
	fi
else
	printf '   skipped: no demo/\n'
fi
rm -rf "$dir"

for size in 320x180 1280x720; do
	step "physics at $size"
	for check in develop order arrhenius cast front roller take meter negative repeats handover alpha glstate; do
		if out=$("$INTEST" --$check --size $size 2>&1); then
			pass "intest --$check: $( printf '%s\n' "$out" | grep -v '^$' | tail -1 )"
		else
			fail "intest --$check at $size"
			printf '%s\n' "$out" | sed 's/^/      /'
		fi
	done
done

# The whole physics list again on Apple's SOFTWARE renderer, which is what
# GitHub's macOS runners have. It is not repeatable at the last bit (repousse's
# resize check failed CI by one ulp), so a check that asserts exactness on this
# Mac's GPU is found here before CI finds it.
step "physics at 320x180 on the software renderer (CI's)"
for check in develop order arrhenius cast front roller take meter negative repeats handover alpha glstate; do
	if out=$(INTEST_RENDERER=software "$INTEST" --$check --size 320x180 2>&1); then
		pass "intest --$check (software): $( printf '%s\n' "$out" | grep -v '^$' | tail -1 )"
	else
		fail "intest --$check at 320x180 on the software renderer -- run: INTEST_RENDERER=software $INTEST --$check --size 320x180"
		printf '%s\n' "$out" | sed 's/^/      /'
	fi
done

# The physics again, driven the way Resolume drives it: SetTime in milliseconds
# from where Arena's clock stood (88113.55 s), the unit decided by the plugin's
# own vote, and every instant drawn three times (preview, output, thumbnail).
# Each check's numbers must hold as they do on the harness's declared seconds.
step "physics at 320x180 on Resolume's clock (ms, voted, every instant drawn 3 times)"
for check in develop order arrhenius cast front roller take meter; do
	if out=$("$INTEST" --$check --size 320x180 --host-clock ms --repeat 3 2>&1); then
		pass "intest --$check (ms, 3x): $( printf '%s\n' "$out" | grep -v '^$' | tail -1 )"
	else
		fail "intest --$check on Resolume's clock -- run: $INTEST --$check --size 320x180 --host-clock ms --repeat 3"
		printf '%s\n' "$out" | sed 's/^/      /'
	fi
done

# Alone, in its own process: it times the FIRST constructor, which nothing else
# may have run before it.
step "construct"
if out=$("$INTEST" --construct 2>&1); then
	pass "intest --construct: $( printf '%s\n' "$out" | grep -v '^$' | tail -1 )"
else
	fail "intest --construct"
	printf '%s\n' "$out" | sed 's/^/      /'
fi

step "names"
if out=$("$INTEST" --names 2>&1); then
	pass "$( printf '%s\n' "$out" | grep -v '^$' | tail -1 )"
else
	fail "intest --names"
	printf '%s\n' "$out" | sed 's/^/      /'
fi

#---------------------------------------------------------------------------
# --pipe, in the fleet's frame format. Two and a half frames in must be exactly
# two frames out and a clean exit -- a partial frame is the end of the stream,
# never a frame -- and a cue naming no parameter must be refused rather than
# silently doing nothing to a take.
#---------------------------------------------------------------------------
step "pipe"
W=64; H=36
frame=$(( W * H * 4 ))
raw=$( mktemp ); cues=$( mktemp ); out=$( mktemp )
head -c $(( frame * 5 / 2 )) /dev/zero > "$raw"
got=$( "$INTEST" --pipe --size ${W}x${H} < "$raw" 2>/dev/null | wc -c | tr -d ' ' )
status=${PIPESTATUS[0]}
if [ "$status" -eq 0 ] && [ "$got" = "$(( frame * 2 ))" ]; then
	pass "2.5 frames in, exactly 2 frames out, clean exit"
else
	fail "2.5 frames in gave $got bytes out (want $(( frame * 2 ))), exit $status"
fi
# Read from a file, not a pipe: a writer killed by SIGPIPE would fail the
# pipeline whatever intest did, and the refusal would pass for the wrong reason.
printf '0 No Such Control 0.5\n' > "$cues"
"$INTEST" --pipe --size ${W}x${H} --script "$cues" < "$raw" >/dev/null 2>&1
status=$?
if [ "$status" -eq 2 ]; then
	pass "a cue naming no parameter is refused (exit 2)"
else
	fail "a cue naming no parameter gave exit $status, not 2"
fi
# A reader that hangs up early (`| head -c 1`, ffmpeg dying) must end the run
# with exit 1 and a message, not SIGPIPE's silent 141: the harness IGNORES
# SIGPIPE, so the write fails and says so. PIPESTATUS is bash; zsh has none.
head -c $(( frame * 20 )) /dev/zero > "$raw"
"$INTEST" --pipe --size ${W}x${H} < "$raw" 2>/dev/null | head -c 1 >/dev/null
status=${PIPESTATUS[0]}
if [ "$status" -eq 1 ]; then
	pass "a closed stdout ends the run with exit 1, not SIGPIPE"
else
	fail "a closed stdout gave exit $status, not 1"
fi
# A failed render ends the run with exit 1 too.
"$INTEST" --pipe --size ${W}x${H} --fail-render-at 3 < "$raw" >/dev/null 2>&1
status=$?
if [ "$status" -eq 1 ]; then
	pass "a failed render ends the run with exit 1"
else
	fail "a failed render gave exit $status, not 1"
fi
# An option STEPS between cues. Mode 0 (Take, never pressed: the viewfinder,
# which is the clip) at frame 0 and Mode 1 (Continuous, which takes on its first
# frame) at frame 4: frames 0-3 must be the clip and frame 4 a print. A ramp
# would put 0.5 on frame 2, which rounds to Continuous and prints two frames
# early.
python3 -c "import sys; sys.stdout.buffer.write(bytes([200,120,60,255]) * ($W * $H * 6))" > "$raw"
printf '0 Mode 0\n4 Mode 1\n' > "$cues"
"$INTEST" --pipe --size ${W}x${H} --script "$cues" < "$raw" > "$out" 2>/dev/null
if python3 - "$out" "$raw" $frame <<'PY'
import sys
data = open(sys.argv[1], 'rb').read(); src = open(sys.argv[2], 'rb').read(); n = int(sys.argv[3])
f = [data[i * n:(i + 1) * n] for i in range(6)]
ok = len(data) == 6 * n and all(f[i] == src[:n] for i in range(4)) and f[4] != src[:n]
sys.exit(0 if ok else 1)
PY
then
	pass "an option cue steps (frames 0-3 the viewfinder, 4 a print), no ramp between"
else
	fail "an option cue did not step -- see the loadScript/valueAt kinds in tools/intest/main.cpp"
fi
# An event cue fires on its frame only: in Take mode with the Take at frame 2,
# frames 0 and 1 are the viewfinder and frames 2 on are a print.
printf '0 Mode 0\n2 Take 1\n' > "$cues"
"$INTEST" --pipe --size ${W}x${H} --script "$cues" < "$raw" > "$out" 2>/dev/null
if python3 - "$out" "$raw" $frame <<'PY'
import sys
data = open(sys.argv[1], 'rb').read(); src = open(sys.argv[2], 'rb').read(); n = int(sys.argv[3])
f = [data[i * n:(i + 1) * n] for i in range(6)]
ok = len(data) == 6 * n and f[0] == src[:n] and f[1] == src[:n] and f[2] != src[:n] and f[3] != src[:n]
sys.exit(0 if ok else 1)
PY
then
	pass "an event cue fires on its frame: Take at 2 leaves 0-1 the viewfinder and prints from 2"
else
	fail "an event cue did not fire where it should"
fi
# Resolume draws every instant two or more times at one SetTime, in
# milliseconds. A print developed per CALL rather than per second of film comes
# up three times fast, and the preview and output disagree. A moving clip, the
# defaults (Continuous, which takes on its first frame), 30 frames: drawn once
# and three times per instant must be the same bytes.
python3 -c "
import sys
w, h = $W, $H
out = bytearray()
for f in range(30):
    for y in range(h):
        for x in range(w):
            out += bytes([(x * 4 + f * 3) % 256, (y * 7 + f) % 256, (x + y + f * 5) % 256, 255])
sys.stdout.buffer.write(out)" > "$raw"
once=$( mktemp ); thrice=$( mktemp )
"$INTEST" --pipe --size ${W}x${H} --host-clock ms < "$raw" > "$once" 2>/dev/null
"$INTEST" --pipe --size ${W}x${H} --host-clock ms --repeat 3 < "$raw" > "$thrice" 2>/dev/null
if [ "$( wc -c < "$once" | tr -d ' ' )" = "$(( frame * 30 ))" ] && cmp -s "$once" "$thrice"; then
	pass "every instant drawn 3 times on Resolume's ms clock is byte for byte the instant drawn once"
else
	fail "drawn 3 times is not drawn once ($( cmp -l "$once" "$thrice" 2>/dev/null | wc -l | tr -d ' ' ) bytes differ) -- see the repeat guard in Instant::nowSeconds"
fi
rm -f "$raw" "$cues" "$out" "$once" "$thrice"

step "sweep"
if out=$(python3 tools/sweep.py --binary "$INTEST" 2>/dev/null); then
	pass "$( printf '%s\n' "$out" | tail -1 )"
else
	fail "tools/sweep.py reports a dead control"
	printf '%s\n' "$out" | grep -E '^DEAD|DEAD CONTROLS' | sed 's/^/      /'
fi

step "bench (for the record)"
"$INTEST" --bench --frames 60 2>&1 | sed -n '3,6p' | sed 's/^/   /'

BUNDLE="$BUILD/Instant.bundle"
BIN="$BUNDLE/Contents/MacOS/Instant"

if [ "$(uname)" = "Darwin" ] && [ -d "$BUNDLE" ]; then
	step "registration"
	# `nm ... | grep -q X` FAILS when grep FINDS its match under `set -o pipefail`:
	# grep exits at once, nm takes SIGPIPE, and the pipeline reports failure.
	# Capture and match instead of piping.
	syms=$(nm -gU "$BIN" 2>/dev/null)
	case "$syms" in
		*_plugMain*) pass "exports plugMain" ;;
		*) fail "no plugMain -- the bundle contains no plugin" ;;
	esac

	step "lipo"
	archs=$(lipo -archs "$BIN" 2>/dev/null)
	case "$archs" in *arm64*) pass "arm64 present" ;; *) fail "no arm64 (got: $archs)" ;; esac
	case "$archs" in *x86_64*) pass "x86_64 present" ;; *) fail "no x86_64 (got: $archs) -- a universal build was asked for" ;; esac

	step "plist"
	exe=$(/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$BUNDLE/Contents/Info.plist" 2>/dev/null)
	ident=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$BUNDLE/Contents/Info.plist" 2>/dev/null)
	if [ -n "$exe" ] && [ -f "$BUNDLE/Contents/MacOS/$exe" ]; then
		pass "CFBundleExecutable ($exe) is on disk"
	else
		fail "CFBundleExecutable is '$exe' but no such binary exists -- codesign will fail after the tag"
	fi
	if [ "$ident" = "com.stoatworks.ffgl.instant" ]; then
		pass "CFBundleIdentifier is $ident"
	else
		fail "CFBundleIdentifier is '$ident'"
	fi

	step "codesign"
	tmp=$(mktemp -d)
	cp -R "$BUNDLE" "$tmp/" 2>/dev/null
	if codesign --force --sign - --timestamp=none "$tmp/Instant.bundle" >/dev/null 2>&1; then
		pass "ad-hoc signs (the command the release job runs)"
	else
		fail "ad-hoc signing failed"
	fi
	rm -rf "$tmp"

	step "oxbow"
	OXBOW="${OXBOW:-$OXBOW_REPO/build/oxbow}"
	if [ -x "$OXBOW" ]; then
		probe=$("$OXBOW" probe "$BUNDLE" 2>&1)
		for want in "name:        SW Instant" "id:          IN01" "type:        effect"; do
			case "$probe" in
				*"$want"*) pass "host sees '$want'" ;;
				*) fail "host does not see '$want' -- see: $OXBOW probe $BUNDLE" ;;
			esac
		done
		self=$("$OXBOW" selftest "$BUNDLE" 2>&1)
		case "$self" in
			*"selftest:    PASS"*) pass "instantiates through plugMain and renders 120 frames" ;;
			*) fail "oxbow selftest did not pass -- see: $OXBOW selftest $BUNDLE" ;;
		esac
	else
		printf '   skipped: oxbow not built at %s\n' "$OXBOW"
	fi
fi

# ---------------------------------------------------------------------------
# Arena presets: the XML compiled into the plugin (presets/arena/**.xml) must be
# what presets/arena.json says, built by the fleet kit in
# stoatworks-backend/resolume-presets. The kit lives outside this repo, so a
# machine without the backend checkout skips the check.
# ---------------------------------------------------------------------------
step "Arena presets"
KIT="${ARENA_PRESETS_KIT:-$HOME/Projects/infrastructure/stoatworks-backend/resolume-presets/arena_presets.py}"
if [[ ! -f "$KIT" ]]; then
	printf '   skipped: no kit at %s -- presets/arena/**.xml is UNCHECKED\n' "$KIT"
elif python3 "$KIT" build . --check >/dev/null 2>&1; then
	pass "presets/arena/**.xml agrees with presets/arena.json"
else
	fail "presets/arena/**.xml is stale: run $KIT build ."
fi

printf '\n'
if [ "$failures" -eq 0 ]; then
	printf '\033[32mall checks passed\033[0m\n'
else
	printf '\033[31m%d check(s) failed\033[0m\n' "$failures"
fi
exit $(( failures > 0 ? 1 : 0 ))
