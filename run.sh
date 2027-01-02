#!/usr/bin/env bash
# Build and run. It says what is missing, and how to install that.
#
#   ./run.sh                    BeeModel, in a window, with a few shapes
#   ./run.sh FILE.bee           the same with a file; a .3dm, .blend, .glb, .gltf, .obj, .stl, .step or .3mf file is imported
#   ./run.sh actions            three friends who walk, wave, sit, jump and dance, all by ready actions: Space plays it
#   ./run.sh hands              up some steps to a cup, which goes from hand to hand, while somebody comes over a hill: Space plays it
#   ./run.sh poses              Mika walks by two poses and their mirror images, Nib stands like a hero, and a head from a GLB file says what it thinks of that: Space plays it
#   ./run.sh path               a car that winds around cones, a camera and a paper plane on paths, and somebody who walks around a table: Space plays it, Tab and a drag of a point change it at once
#   ./run.sh squash             two who jump and two balls, as usual and as in a drawn cartoon, on every second frame: Space plays it
#   ./run.sh words              three who do what no ready action does, made from words by NVIDIA's Kimodo: Space plays it, and above the blocks you type what somebody does
#   ./run.sh get-motion [small] fetch and build the program that makes such movements, 9 GB, into your home; it needs a graphics card (tools/motion.sh)
#   ./run.sh robin              a boy who was only a drawing, with bones and a mouth: he walks, waves, talks and jumps. Space plays it, and "From a drawing…" in the Library makes another
#   ./run.sh get-drawing [small] fetch and build the programs that make somebody of a drawing, 18 GB, into your home; they need a graphics card (tools/drawing.sh)
#   ./run.sh swing              a cat, a rabbit, a robot and a woman with long hair: tails, ears, hair and scarves that swing along, and a wind at the end: Space plays it
#   ./run.sh animals            a dog walks up to a child and sits down, a horse goes by, and a bird flies from a branch to a hand: Space plays it
#   ./run.sh sky                one day in a street: morning, noon, evening, sunset and night, each shot with its own time, and then a day that goes by. Space plays it
#   ./run.sh cartoonsky         the same as a cartoon, with a sky of a few flat colours
#   ./run.sh photo              pictures that look more real: an ear and a candle with light in them, new and worn crates, and a neon sign at night, as a photograph and as an old film. F12 makes a picture, which shows all of it
#   ./run.sh fog                mist that rises in a street, a lamp at night with a halo, and an attic with the sun in beams: F12 makes a picture, which shows all of it
#   ./run.sh land               landscapes: somebody comes over a hill, and a lake in the mountains, dunes, an island, and hills behind a street: Shift+Space plays it; a click on one and Properties, Object changes it
#   ./run.sh bend               a house that dances, with its door and windows, a lamp that bows, posts that are twisted or uneven, and a car in a cage of points to drag: Space plays it
#   ./run.sh flow               somebody of thirteen basic shapes, the same as one smooth skin that follows when you move a shape, and a third one that walks: Space plays it
#   ./run.sh gears              a motor that turns four gears by physics, and a nut that goes down a bolt: Space plays it, and Properties, Modifiers changes their teeth and sizes
#   ./run.sh meadow             a hill with 10,000 tufts of grass, flowers, rocks and birches, a bench, and Mika for whom a way stays free: Space plays it, and Properties, Modifiers changes how many there are
#   ./run.sh magnet             a cup for a table, a lantern for a roof and a wall for another wall, with the magnet on: click one, press G and point at where it goes
#   ./run.sh storm              a night with lightning, whose thunder comes after it, and a walk through the snow that leaves prints. Properties, World, Lightning has more of it
#   ./run.sh valley             a wooded valley: a river finds its way into a lake, and a car drives on a road that has a bridge over it. Properties, Roads, rivers and a wood lays others
#   ./run.sh weather            a street in the rain, in the snow and in a storm at night, and a kitchen that stays dry: Shift+Space plays it, F12 makes a picture
#   ./run.sh letters            words as solid letters: a title that falls letter by letter and bounces, and a shop with its name, a number on its door and a window that says it in Dutch too: Space plays it
#   ./run.sh buildings          a street of ten buildings with lit rooms behind their windows, by day, at night, past the windows and as a cartoon: Space plays it
#   ./run.sh door               Mika leaves a house at night, by ready actions: the door opens, and the windows light the street: Space plays it
#   ./run.sh trees              every kind of tree, round and with single leaves, ivy on a wall, plants in pots, and a wood of a hundred trees in the wind: Space plays it
#   ./run.sh game               Mika as a file for games, build/mika.glb, with bones, 26 movements and a face: it opens in Godot and in Blender, and here it plays them one after another
#   ./run.sh print              a coaster with a bee for a 3D printer, in two colours: it is in build/coaster.3mf for your slicer, and File, Export… makes it again at another size
#   ./run.sh toblender [SAMPLE]  hands a sample, the cartoon unless you name another, to the Blender of this computer: it is in build/SAMPLE.blend, and opens there. Space plays it
#   ./run.sh page               web pages of three things, in build/pages, and opens one in your browser: turn it, play it, tap a part. They need no network, and can be sent to anybody
#   ./run.sh fur                a dog and a cat with fur on a lawn, and a plush bear on a carpet: play it, and F12 makes a picture with all strands
#   ./run.sh blur               a little film of fast things, sharp and with motion blur: Render, Film… makes it, and F12 a picture of a moment
#   ./run.sh mistakes           a little film with a mistake in each shot but the first: Check, in the Film, finds them, and Repair puts them right
#   ./run.sh versions           one shot in three versions side by side, playing in step: Use takes one, Keep only drops the others, and Another version begins the next
#   ./run.sh camera             the same film with a camera for each shot by its name: a close-up, over a shoulder, a pan, one that follows; the menu Camera, in the Film, changes it
#   ./run.sh faces            a little film of three who talk, with moving mouths, moods and blinking: Shift+Space plays it
#   ./run.sh languages          the film of the last cookie in English, Dutch, French and German: a click on a language in the Languages shows and speaks it, and "Language and shape", in the Film, makes it upright for a phone
#   ./run.sh voices             the same film to be heard: spoken lines, somebody who tells it, and music; Shift+Space plays it
#   ./run.sh effects            a little film of footsteps on five floors and of things that fall, heard by themselves, with music that makes room: Shift+Space plays it
#   ./run.sh make-film FILE.bee FILM.mp4 [quality=Draft]   make the film of that scene here in the terminal, without a window; a word as draft or film, in place of the file, takes that example
#   ./run.sh help-film FOLDER   on another computer: make some of the pictures of a film, in a folder that both computers see
#   ./run.sh cartoon            the same film, drawn: flat colours and lines of ink; Properties, Material, Cartoon changes that
#   ./run.sh draft              that drawn film again, as a draft: F12 makes a picture in about a second, and Render, Film… the whole film many times sooner
#   ./run.sh youtube            the same film, with Properties at the folder for YouTube: Make the folder makes it, with all that goes with it
#   ./run.sh titles             that film with a title, balloons, subtitles and credits in its pictures
#   ./run.sh series             that film as the first episode of a series: Properties, Film, Series begins the second one, with the same characters, voices and look
#   ./run.sh get-voices [small] fetch the program and the voices that speak new lines, 0.4 GB, into your home (tools/voices.sh)
#   ./run.sh get-voices atlas   fetch Atlas TTS, one small and quick English voice, 10 MB: Edit, Settings, Text to speech chooses it
#   ./run.sh get-music          fetch GroovaMusic, which makes music and songs of a few words, 16 GB, for a graphics card of NVIDIA; needs the permission of Ant Group (tools/music.sh)
#   ./run.sh film               a small film of a bee: four shots, two sets, two characters; Shift+Space plays it
#   ./run.sh script             the same film with its script beside the view: change it, or let the assistant write one from an idea
#   ./run.sh characters         the characters of the library, all with the same bones and the same movements: Space plays it
#   ./run.sh library            six teapots of ready materials, with the library beside them: its materials, and free models and materials from the net
#   ./run.sh sets               a film through a kitchen, a street and a forest of the library, which is beside it, with sets and props to add: Shift+Space plays it
#   ./run.sh falling            a scene of things that fall and knock each other over: Space plays it
#   ./run.sh breaking           a scene of things that break, and of joints: a wall, glass, pots, a door, a motor
#   ./run.sh cloth              a cloth over a table, a curtain and a net: Space plays it, here and in the next ones
#   ./run.sh chest              a chest whose lid opens, a door beside a bookcase, and a ball that falls: ask the assistant what happens (AI menu)
#   ./run.sh soft               jelly, rubber and a cushion under a weight
#   ./run.sh wind               a flag, a fan, a whirl that lifts leaves, and a magnet
#   ./run.sh rain               rain, snow, sparks, leaves and a fountain
#   ./run.sh water              a tank in which a block of water falls over, and a tap that fills a bowl
#   ./run.sh float              what floats in a pool and what sinks, and honey over a plate
#   ./run.sh moving             a scene of things that move by keys, with the Timeline below it: Space plays it
#   ./run.sh bones              a figure that walks and waves, and a worm, with bones in them: Space plays it
#   ./run.sh nodes              a scene of materials that are made of nodes: bricks, wood, marble, rust
#   ./run.sh paint              a ball, a mug and a block to paint on, with the brush in your hand and the UV editor beside them
#   ./run.sh shaping            a block for the knife, a sheet to pull hills out of, and two blocks shaded otherwise: Tab, then K or O
#   ./run.sh sculpt             two balls of clay, one already a face, with the brush for sculpting in your hand
#   ./run.sh weights            the figure with bones, in the colours of how much the chest moves: paint that
#   ./run.sh sketch             a bracket that is a sketch, to draw on: L, R, C and A draw, a click on a size changes it, Tab ends it
#   ./run.sh cad                parts that are made of sketches: a plate, a wheel, a pin
#   ./run.sh rhino              things on a desk from a Rhino file, made from its exact surfaces
#   ./run.sh cuts               parts that are cut from each other, which go into a STEP file with their true round sides
#   ./run.sh rounds             parts whose cuts have round edges, or edges that are cut off
#   ./run.sh blender            a file that Blender made, with its materials, lights and camera: F12 makes a picture of it
#   ./run.sh rig                skeletons that Blender made, with what they move: Space plays them
#   ./run.sh toys               a GLB file, which Blender made too, in which a ring turns: Space plays it
#   ./run.sh crates             a sample with pictures on materials: try Shading, Rendered
#   ./run.sh model [FILE.bee] --do "shot OUT.ppm"      without a window, by a script, as below
#   ./run.sh render             the same with a table, lights and a camera: F12 makes a picture of it, and Render, Make a film… a film
#   ./run.sh widgets            the widgets of the interface, in a window
#   ./run.sh widgets --do "click File; shot OUT.ppm"   without a window, by a script (BeeUi/shell/src/script.blood)
#   ./run.sh build              only build, into build/
#   ./run.sh test               the packages' tests
#   ./run.sh window             test the window itself, without a screen (tools/test_window.sh)
#   ./run.sh saving             test opening and saving in BeeModel, without a window (tools/test_saving.sh)
#   ./run.sh editing            test selecting, moving, edit mode and undo in BeeModel, without a window (tools/test_editing.sh)
#   ./run.sh commands           test finding a command by typing, the menus, the numbers of the last step and the undo history (tools/test_commands.sh)
#   ./run.sh screens            test areas in windows of their own on a second monitor, without a screen (tools/test_screens.sh)
#   ./run.sh areas              test dividing the window, several views, and the Outliner, without a window (tools/test_areas.sh)
#   ./run.sh timeline           test keys, the Timeline and the curves, without a window (tools/test_timeline.sh)
#   ./run.sh speed              how fast BeeModel is on this computer, scene by scene, without a window; names of samples after it measure only those (tools/speed.sh)
#   ./run.sh filming            test shots, the Film and films made of shots, without a window (tools/test_film.sh)
#   ./run.sh casting            test the library of characters, without a window (tools/test_characters.sh)
#   ./run.sh shelves            test the materials of the library, its words, and what comes from the net, without a window (tools/test_library.sh)
#   ./run.sh staging            test the library of sets and props, without a window (tools/test_sets.sh)
#   ./run.sh acting             test ready actions and their blocks in time, without a window (tools/test_actions.sh)
#   ./run.sh reaching           test hands that take, hold and reach, feet on steps and eyes that follow, without a window (tools/test_hands.sh)
#   ./run.sh wording            test movements from words, with a stand-in for the program that makes them, without a window (tools/test_words.sh)
#   ./run.sh squashing          test squash and stretch, and drawings that stay for some frames, without a window (tools/test_squash.sh)
#   ./run.sh driving            test paths and what goes along them, without a window (tools/test_paths.sh)
#   ./run.sh swinging           test tails, ears, hair and scarves that swing along, without a window (tools/test_swing.sh)
#   ./run.sh posing             test poses, and the face shapes of GLB files, without a window (tools/test_poses.sh)
#   ./run.sh creatures          test animals on four legs and birds, without a window (tools/test_animals.sh)
#   ./run.sh skies              test the sky by the time of day, without a window (tools/test_sky.sh)
#   ./run.sh portraying         test characters from drawings, with a stand-in for the programs that make them, without a window (tools/test_drawing.sh)
#   ./run.sh weathers           test rain, snow, storms and dry rooms, without a window (tools/test_weather.sh)
#   ./run.sh photos             test skin, worn things, clear backgrounds and the look of a photograph, without a window (tools/test_photo.sh)
#   ./run.sh fogs               test fog, halos and beams of light, without a window (tools/test_fog.sh)
#   ./run.sh building           test buildings and the rooms behind their windows, without a window (tools/test_buildings.sh)
#   ./run.sh lettering          test words as solid letters, without a window (tools/test_letters.sh)
#   ./run.sh lands              test landscapes, without a window (tools/test_land.sh)
#   ./run.sh growing            test trees, bushes and ivy, without a window (tools/test_trees.sh)
#   ./run.sh modelling          test bending, cages and other ways to model, without a window (tools/test_models.sh)
#   ./run.sh snapping           test the magnet, and putting one thing on another, without a window (tools/test_magnet.sh)
#   ./run.sh furs               test fur, hair and grass, without a window (tools/test_fur.sh)
#   ./run.sh blurring           test motion blur in pictures and films, without a window (tools/test_blur.sh)
#   ./run.sh checking           test the check and the repair of shots, by hand and by an AI, without a window (tools/test_checks.sh)
#   ./run.sh titling            test titles, balloons, subtitles and credits, without a window (tools/test_titles.sh)
#   ./run.sh talking            test faces, spoken lines and voices, without a window (tools/test_faces.sh)
#   ./run.sh sounding           test voices, sounds and films with sound, without a window (tools/test_sound.sh)
#   ./run.sh comparing          test versions of a shot, side by side, by commands and by an AI, without a window (tools/test_versions.sh)
#   ./run.sh translating        test films in other languages and shapes, without a window (tools/test_languages.sh)
#   ./run.sh episodes           test the episodes of a series, without a window (tools/test_series.sh)
#   ./run.sh stepping           test footsteps, bumps and music that makes room, without a window (tools/test_effects.sh)
#   ./run.sh drawing            test the cartoon look, without a window (tools/test_cartoon.sh)
#   ./run.sh drafting           test drafts in pictures and films, and compare them with what rays make, without a window (tools/test_draft.sh)
#   ./run.sh starting           test that what the graphics card needs is kept from one start to the next, without a window (tools/test_kept_shaders.sh)
#   ./run.sh leaving            test films that are made in the background, and by several computers, without a window (tools/test_leaving.sh)
#   ./run.sh publishing         test where things come from, credits and the folder for YouTube, without a window (tools/test_youtube.sh)
#   ./run.sh bending            test cloth, soft bodies, wind, particles and liquid in BeeModel, without a window (tools/test_bending.sh)
#   ./run.sh boning             test bones in BeeModel, without a window (tools/test_bones.sh)
#   ./run.sh uv                 test unwrapping and the UV editor in BeeModel, without a window (tools/test_uv.sh)
#   ./run.sh sketching [quick]  test sketches in BeeModel, and compare solids and STEP files with beemodelrt's (tools/test_sketching.sh)
#   ./run.sh materials          test materials and pictures on things in BeeModel, without a window (tools/test_materials.sh)
#   ./run.sh weaving [quick]    test the node editor in BeeModel, and compare nets of nodes with beemodelrt's (tools/test_nodes.sh)
#   ./run.sh importing          test importing Blender, Rhino, OBJ, STL, STEP and 3MF files in BeeModel, without a window (tools/test_importing.sh)
#   ./run.sh exporting          test exporting GLB, OBJ, STL, STEP, 3MF and USDZ files from BeeModel, without a window (tools/test_exporting.sh)
#   ./run.sh blendout           test the Blender files that BeeModel exports, without a window, in Blender if it is there (tools/test_blend_out.sh)
#   ./run.sh paging             test the web pages that BeeModel exports, without a window, in a browser too if node and Playwright are there (tools/test_page.sh)
#   ./run.sh ai [PART...]       test the assistant, and other AI programs at the controls, without a window (tools/test_ai.sh)
#   ./run.sh tokens [JOB...]    how much an AI reads and writes for ten fixed jobs, without an AI (tools/tokens.py)
#   ./run.sh together           test that all of it works together, without a window (tools/test_together.sh)
#   ./run.sh files              compare .bee files with what beemodelrt makes of them (tools/test_files.sh)
#   ./run.sh modifiers          compare what modifiers make with what beemodelrt makes (tools/test_modifiers.sh)
#   ./run.sh cutting            compare the knife, normals set by hand and proportional editing with beemodelrt (tools/test_cutting.sh)
#   ./run.sh rhinos FOLDER      compare what is read in a folder of Rhino files with what Rhino's own library reads (tools/test_rhino.sh)
#   ./run.sh exchange           compare what is read in OBJ, STL, STEP, HDR and EXR files with what beemodelrt reads (tools/test_exchange.sh)
#   ./run.sh blending           compare what comes of Blender and glTF files, and what is exported, with what beemodelrt makes (tools/test_blender.sh)
#   ./run.sh unwrapping         compare how meshes are laid flat with what beemodelrt does (tools/test_unwrapping.sh)
#   ./run.sh painting [quick]   test painting in BeeModel, and compare strokes with beemodelrt's (tools/test_painting.sh)
#   ./run.sh sculpting [quick]  test sculpting and painting bone weights in BeeModel, and compare strokes with beemodelrt's (tools/test_sculpting.sh)
#   ./run.sh rendering [quick]  test making pictures and films in BeeModel, and compare them with beemodelrt's (tools/test_rendering.sh)
#   ./run.sh physics            compare how things fall with beemodelrt, frame by frame (tools/test_physics.sh)
set -euo pipefail
from="$PWD"
cd "$(dirname "$0")"
# That needs nothing of what follows.
if [[ "${1:-}" == get-voices ]]; then shift; exec tools/voices.sh "$@"; fi
if [[ "${1:-}" == get-music ]]; then shift; exec tools/music.sh "$@"; fi
if [[ "${1:-}" == get-drawing ]]; then shift; exec tools/drawing.sh "$@"; fi
if [[ "${1:-}" == get-motion ]]; then shift; exec tools/motion.sh "$@"; fi
# Where Blood's installer puts it, if the shell doesn't know that yet.
command -v blood >/dev/null || PATH="$HOME/.blood/bin:$PATH"
# The C has #embed, which clang knows from 19 on.
if [[ -z "${BLOOD_CC:-}" ]]; then
    for cc in clang-22 clang-21 clang-20 clang-19 clang; do command -v $cc >/dev/null && { BLOOD_CC="$cc"; break; }; done
fi
export BLOOD_CC="${BLOOD_CC:-clang}"
missing=()
for tool in "$BLOOD_CC" glslc wayland-scanner; do command -v "$tool" >/dev/null || missing+=("$tool"); done
if ((${#missing[@]})); then
    echo "run.sh: not found: ${missing[*]}. To install what the build needs:" >&2
    echo "  Arch, Omarchy:  sudo pacman -S --needed clang lld shaderc wayland libxkbcommon fontconfig vulkan-headers vulkan-icd-loader" >&2
    echo "  Ubuntu 24.04:   sudo tools/deps_ubuntu.sh" >&2
    exit 1
fi
if ! command -v blood >/dev/null; then
    echo "run.sh: Blood isn't installed. Get its installer, read it, and run it:" >&2
    echo "  curl -fsSL https://blood-lang.org/install.sh -o /tmp/blood-install.sh" >&2
    echo "  sh /tmp/blood-install.sh --version 0.0.27" >&2
    exit 1
fi
what="${1:-model}"
shopt -s nocasematch
if [[ "$what" == *.bee || "$what" == *.3dm || "$what" == *.blend || "$what" == *.glb || "$what" == *.gltf || "$what" == *.obj || "$what" == *.stl || "$what" == *.step || "$what" == *.stp || "$what" == *.3mf ]]; then what=model; else shift || true; fi
shopt -u nocasematch
# What the C includes, made anew if a source of it changed.
gen=BeeUi/window/gen/window
if [[ ! -e "$gen/ui.frag.inc" || -n "$(find BeeUi/window/c BeeUi/window/shaders tools/gen_window.sh -newer "$gen/ui.frag.inc" -print -quit)" ]]; then tools/gen_window.sh; fi
gen=BeeModel/view/gen/view
if [[ ! -e "$gen/done" || -n "$(find BeeModel/view/c BeeModel/view/shaders BeeUi/window/c/bee_gpu.h tools/gen_view.sh -newer "$gen/done" -print -quit)" ]]; then tools/gen_view.sh; fi
mkdir -p build
build() { blood build widgets.main -o build/widgets; }
build_model() { blood build beemodel.main -o build/beemodel; }
case "$what" in
    widgets) build; exe="$PWD/build/widgets"; cd "$from"; exec "$exe" "$@" ;;
    model) build_model; exe="$PWD/build/beemodel"; cd "$from"; exec "$exe" "$@" ;;
    make-film) build_model; exe="$PWD/build/beemodel"; cd "$from"; exec "$exe" --render "$@" ;;
    help-film) build_model; exe="$PWD/build/beemodel"; cd "$from"; exec "$exe" --help-film "$@" ;;
    render) build_model; exe="$PWD/build/beemodel"; cd "$from"; exec "$exe" --still "$@" ;;
    bend | flow | gears | meadow | magnet | valley | storm | versions | languages | series | titles | falling | breaking | squash | swing | animals | blur | sky | cartoonsky | photo | fog | weather | trees | fur | land | buildings | door | letters | mistakes | camera | cloth | soft | wind | rain | water | float | chest | characters | sets | library | actions | hands | words | robin | poses | path | faces | voices | effects | cartoon | draft | youtube | film | script | moving | bones | nodes | paint | shaping | sculpt | weights | sketch | cad | cuts | rounds) build_model; exec build/beemodel "$what" "$@" ;;
    blender) build_model; exec build/beemodel BeeModel/blend/samples/blender.blend "$@" ;;
    rig) build_model; exec build/beemodel BeeModel/blend/samples/bones.blend "$@" ;;
    toys) build_model; exec build/beemodel BeeModel/gltf/samples/toys.glb "$@" ;;
    rhino) build_model; exec build/beemodel BeeModel/rhino/samples/desk.3dm "$@" ;;
    game)
        build_model
        build/beemodel --do "run character.add like=Mika; run file.export path=build/mika.glb objects=Selected clips=all replace=true" >/dev/null
        echo "run.sh: $PWD/build/mika.glb is for Godot, Blender and other programs; BeeModel shows now what is in it. Space plays it."
        exec build/beemodel build/mika.glb "$@" ;;
    print)
        build_model
        build/beemodel print --do "run file.export path=build/coaster.3mf replace=true" >/dev/null
        echo "run.sh: $PWD/build/coaster.3mf is for PrusaSlicer, OrcaSlicer or Bambu Studio."
        exec build/beemodel print "$@" ;;
    toblender)
        build_model; sample="${1:-cartoon}"; file="$PWD/build/$sample.blend"; rm -f "$file"
        build/beemodel "$sample" --do "run file.export path=\"$file\"" >/dev/null || exit 1
        if [[ ! -s "$file" ]]; then echo "run.sh: there is no $file. Blender makes it: install that from blender.org, or say where it is with BEE_BLENDER=/path/to/blender" >&2; exit 1; fi
        echo "run.sh: $file is for Blender"
        blender="${BEE_BLENDER:-$(command -v blender || true)}"
        if [[ -n "$blender" ]]; then exec "$blender" "$file"; fi ;;
    page)
        build_model; mkdir -p build/pages
        build/beemodel --do "run select.all; run object.delete; run character.add like=Mika; run file.export path=build/pages/mika.html clips=all save=true replace=true" >/dev/null & jobs=($!)
        build/beemodel cartoon --do "run file.export path=build/pages/cartoon.html replace=true" >/dev/null & jobs+=($!)
        build/beemodel BeeModel/exchange/samples/crates.obj --do "run file.export path=build/pages/crates.html save=true replace=true" >/dev/null & jobs+=($!)
        for j in "${jobs[@]}"; do wait "$j"; done
        echo "run.sh: these open in any browser, without a network:"; printf '  %s\n' "$PWD"/build/pages/*.html
        if command -v xdg-open >/dev/null; then xdg-open "$PWD/build/pages/mika.html" >/dev/null 2>&1 || true; fi ;;
    crates) build_model; exec build/beemodel BeeModel/exchange/samples/crates.obj "$@" ;;
    build) build; build_model ;;
    test) blood check; blood lint; blood test "$@" ;;
    speed) if [ -z "${BEEMODEL:-}" ]; then build_model; fi; exec tools/speed.sh "$@" ;;
    window) build; build_model; tools/test_window.sh ;;
    saving) build_model; tools/test_saving.sh ;;
    editing) build_model; tools/test_editing.sh ;;
    commands) build_model; tools/test_commands.sh ;;
    screens) build_model; tools/test_screens.sh ;;
    areas) build_model; tools/test_areas.sh ;;
    timeline) build_model; tools/test_timeline.sh ;;
    filming) build_model; tools/test_film.sh ;;
    casting) build_model; tools/test_characters.sh ;;
    shelves) build_model; tools/test_library.sh ;;
    staging) build_model; tools/test_sets.sh ;;
    sounding) build_model; tools/test_sound.sh ;;
    stepping) build_model; tools/test_effects.sh ;;
    fogs) build_model; tools/test_fog.sh ;;
    photos) build_model; tools/test_photo.sh ;;
    lettering) build_model; tools/test_letters.sh ;;
    lands) build_model; tools/test_land.sh ;;
    weathers) build_model; tools/test_weather.sh ;;
    growing) build_model; tools/test_trees.sh ;;
    building) build_model; tools/test_buildings.sh ;;
    furs) build_model; tools/test_fur.sh ;;
    modelling) build_model; tools/test_models.sh ;;
    snapping) build_model; tools/test_magnet.sh ;;
    driving) build_model; tools/test_paths.sh ;;
    blurring) build_model; tools/test_blur.sh ;;
    skies) build_model; tools/test_sky.sh ;;
    publishing) build_model; tools/test_youtube.sh ;;
    reaching) build_model; tools/test_hands.sh ;;
    wording) build_model; tools/test_words.sh ;;
    portraying) build_model; tools/test_drawing.sh ;;
    squashing) build_model; tools/test_squash.sh ;;
    posing) build_model; tools/test_poses.sh ;;
    swinging) build_model; tools/test_swing.sh ;;
    creatures) build_model; tools/test_animals.sh ;;
    checking) build_model; tools/test_checks.sh "$@" ;;
    translating) build_model; tools/test_languages.sh "$@" ;;
    episodes) build_model; tools/test_series.sh "$@" ;;
    comparing) build_model; tools/test_versions.sh ;;
    shooting) build_model; tools/test_camera.sh ;;
    titling) build_model; tools/test_titles.sh "$@" ;;
    drafting) build_model; tools/test_draft.sh ;;
    starting) build_model; tools/test_kept_shaders.sh ;;
    leaving) build_model; tools/test_leaving.sh ;;
    drawing) build_model; tools/test_cartoon.sh ;;
    talking) build_model; tools/test_faces.sh ;;
    acting) build_model; tools/test_actions.sh ;;
    bending) build_model; tools/test_bending.sh ;;
    boning) build_model; tools/test_bones.sh ;;
    uv) build_model; tools/test_uv.sh ;;
    materials) build_model; tools/test_materials.sh ;;
    weaving) build_model; tools/test_nodes.sh "$@" ;;
    importing) build_model; tools/test_importing.sh ;;
    exporting) build_model; tools/test_exporting.sh ;;
    blendout) build_model; tools/test_blend_out.sh ;;
    paging) build_model; tools/test_page.sh ;;
    ai) build_model; tools/test_ai.sh "$@" ;;
    tokens) build_model; python3 -I tools/tokens.py build/beemodel "$@" ;;
    together) build_model; tools/test_together.sh ;;
    files) exec tools/test_files.sh "$@" ;;
    modifiers) exec tools/test_modifiers.sh "$@" ;;
    cutting) exec tools/test_cutting.sh "$@" ;;
    exchange) exec tools/test_exchange.sh "$@" ;;
    rhinos) exec tools/test_rhino.sh "$@" ;;
    blending) exec tools/test_blender.sh "$@" ;;
    rendering) build_model; tools/test_rendering.sh "$@" ;;
    painting) build_model; tools/test_painting.sh "$@" ;;
    sculpting) build_model; tools/test_sculpting.sh "$@" ;;
    sketching) build_model; tools/test_sketching.sh "$@" ;;
    unwrapping) exec tools/test_unwrapping.sh "$@" ;;
    physics) exec tools/test_physics.sh "$@" ;;
    *) echo "run.sh: what is $what? See the top of this file." >&2; exit 2 ;;
esac
