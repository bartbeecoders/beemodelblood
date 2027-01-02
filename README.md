# BeeModel in Blood

[BeeModel](https://github.com/bartbeecoders/beemodelrt), a 3D modeller, rebuilt in [Blood](https://blood-lang.org/).
So far: a 3D view that shows the models of a .bee file, where objects and their meshes are selected, moved and changed with undo, and an app of widgets in a window on Linux (Wayland, Vulkan 1.3), with text, menus, number fields and areas that
split and join. [CHANGELOG.md](CHANGELOG.md) has the versions, and what each one brought. The interface library (`BeeUi/ui`, with `BeeUi/text` and `BeeUi/calc`) depends on neither the window nor
any C; `BeeUi/shell` runs an app on it, in a window or from a script.

[Docs/plan.html](Docs/plan.html) is the plan: what is built, what is still to port, and what is new, such as opening Rhino files.

## Build and run

    sudo tools/deps_ubuntu.sh             # Ubuntu 24.04; "test" after it adds what the window test needs
    sudo pacman -S --needed clang lld shaderc wayland libxkbcommon fontconfig vulkan-headers vulkan-icd-loader   # or Arch
    curl -fsSL https://blood-lang.org/install.sh -o install.sh   # read it, then:
    sh install.sh --version 0.0.27
    ./run.sh                              # the other words it takes are at its top

On Omarchy, `./omarchy-install.sh` builds it and puts a button for it on the bar, in the place of the Rattle version's if that is there.
`./omarchy-install.sh --uninstall` gives the button back. The plugin is in `omarchy/`.

## Blood 0.0.27

`workspace.blood` pins the compiler. Blood is in pre-alpha, promises nothing between versions before 1.0, and marks
most of its releases as breaking, so a newer one is a change of its own: `blood toolchain use X.Y.Z`, then
`blood rewrite --to X.Y.Z` and every test. 0.0.27 was the newest when this began (December 2026).

## Layout

One Blood package per folder, in the places and with the names that beemodelrt has:

    BeeUi/<part>             the interface library; packages are named bee_<part>
    BeeUi/examples/<name>    small programs on it
    BeeModel/<part>          the modeller
    BeeModelHome             the website, https://beemodel.hideterms.com, and how to deploy it: see its README.md

`workspace.blood` finds them by itself. In a package: `package.blood`, and `src/` with the tests beside the code in
`*_tests.blood`.

The version is in `BeeModel/app/src/version.blood` and nowhere else in the code. `beemodel --version` and the File menu show it, and an AI is told it.
A new one also gets an entry at the top of `CHANGELOG.md`, which the website shows.

## The 3D view

`BeeModel/scene` has the meshes, places and cameras, `BeeModel/view` gives them to the GPU, and `BeeModel/app` is the window.
The C and the shaders in `BeeModel/view` are beemodelrt's, unchanged. Drag with the middle button to turn, with Shift to pan and with
Ctrl to zoom; the wheel zooms too. Without a middle button, Alt and a drag with the left one turns. It shows meshes with their colours and materials. Lights and cameras are lines.

Sketches are lines, circles and arcs on a plane, with rules and sizes that they keep to, and the solid that is made of them. Add, Sketch begins one, and
Tab goes into the one that is active: L, R, C and A draw, a click on a size changes it, and the Sketch tab of Properties has the depth and the round edges.
`./run.sh sketch`, `cad` and `cuts` open samples.

`./run.sh crates` opens a sample with pictures on its materials, which is an OBJ file with its pictures in `BeeModel/exchange/samples`.

Above each view are the four ways to show it: Wireframe, Solid, Material and Rendered. Rendered shows the scene in its own light: lamps, things that glow, the
sky, shadows, mirrors and glass. It gets finer while nothing changes, as fine as the panel says for F12. The graphics card has to know Vulkan's ray
queries (`VK_KHR_ray_query`); with another one it looks as Material does, and the view says so.

## Areas, the Outliner and Properties

The window is divided into areas. Drag the border between two to move it. The buttons at the right above each one fill the window with it (Ctrl+Space with the
pointer there does too), split it to the right or below, and close it; the menu at its left chooses what it shows: 3D View, Outliner or
Properties. View has Standard layout and Four views: from above, the front and the right, and the one that you had. Each view has its own side and shading, and
keys go to the one under the pointer. How the window is divided is kept for the next time.

An area can have a window of its own, for a second monitor: by the first of the buttons above it, by Own window in its menu, by dragging the free part of the bar above it out of
the window, or for any editor by View, In its own window. All windows show the same scene. Closing one puts its area back where it was. They are kept for the next time as well;
on which monitor they open is up to the desktop. `./run.sh screens` tests it with two monitors, without a screen.

Beside the menus are the pages: Modeling, Sculpting, CAD, UV, Painting, Shading, Animation, Film, Rendering and AI. Each has areas of its own, and Sculpting and
Painting put the brush in your hand. A click on a tab goes there, and so do Ctrl+PageUp and Ctrl+PageDown; the view goes along. + adds a page, and the right
button on a tab gives it another name, puts it back as it came, or removes it. `BeeModel/app/src/pages.blood` has them all.

The Outliner lists every object, in folders with colours, with children under their parents, and at the right whether it can be clicked, is in pictures and is shown.
Two clicks or F2 rename, Tab goes on to the next name, and F2 with several selected gives them one name with numbers or replaces a part of their names. Shift takes a row of them.
Drag objects onto a folder to put them in it, onto an object to hang them on that, between two rows to put them there, and below all rows to take them out; folders can be dragged as well. A shut
folder opens while something is held over it. Rest the pointer on a row, and a card shows a picture of the object or folder, its size and its materials; of a camera, what it sees.
Below the list are a filter; Tidy, which sorts what is in no folder; and a button for a new folder with what is selected. The right button on the empty part of the list has Sort by name,
Open all, Shut all and Preview pictures. M in a view moves what is selected to a folder. All of that can be undone and is in the file.

Properties has a tab each for the object, its modifiers, physics and materials, and for pictures, the film and the view.

Edit, Settings… is a dialog with what holds for the whole program and is kept: Look (theme, accent, size), Sound (volume, which program speaks, the permission for music), Pictures (the graphics card or the processor) and Assistant. `run app.settings page=Sound` opens it at a page. At the bottom right of the window are the version and the frame rate: how many frames a second the window drew just now. It only draws while something moves or changes, so a dash stands there while all is still.

In scripts: `run folder.new name=Wheels`, `run folder.put name=Wheels`, `run folder.sort`, `run folder.order name=Wheels before=Body`, `run object.rename to=Leg`, `run app.page name=Film`, `run app.layout kind=Four`, `run app.tab name=Physics`. A tab is `click Page Film` there. `./run.sh areas` tests all this.

## Selecting, moving and undo

A click selects, a drag draws a box, and Shift adds to it. G moves what is selected, R turns it and S scales it: X, Y or Z then keeps to
an axis (twice for its own one, with Shift for the other two), numbers are typed, Ctrl goes in steps and Shift slowly. A click or Enter
keeps it; the right button or Escape cancels. The tools at the edge of the view do the same with a drag. The Object menu has the rest,
with its keys. End puts what is selected on the ground: its lowest point goes to a height of 0, and a group stays together. Ctrl+Z undoes and Ctrl+Shift+Z redoes.

The magnet in the head of the 3D view has what you move snap to other things, and Ctrl leaves it free for a moment. Without the magnet it is the other way round: Ctrl snaps. Shift+Tab turns it
on and off, also while you move something. Beside it you choose to what: whole steps, points, edges, middles of edges, faces, or anything that is near. A mark shows where it holds on, and the line
below says to what.

- On a face a thing stands or leans without a gap: the side of it that is nearest touches the face. With X, Y or Z only that way counts: a wall that is moved along X ends where the other one begins, and stays as high as it was.
- "Lie flat on faces", in the same list, turns it too: a lamp lies on a sloping roof, and a picture comes with its nearest side against the wall.
- On points and edges the point goes there that you took it by, or else the one that is nearest.
- It works the same for the points of a mesh in edit mode, also onto the rest of that mesh, and for those of a path, which keep their height. What is hidden behind something isn't held on to, unless only edges are shown or you look through.

Object, Put on the active one, does it without the mouse: what is selected goes on top of the one that you clicked last, or under it or against a side, until they touch. `./run.sh magnet` opens a cup, a lantern and a wall to try it with.
In a script that is `run transform.magnet to=Faces flat=true`, `run object.put name=Cup on=Table`, `run object.put name="Wall 2" on="Wall 1" side=Right`. `./run.sh snapping` tests all this.
Not yet: turning something so that it snaps, and snapping to the middle of a face.

The right button opens a round menu with eight things around the pointer: for objects, for the mesh in edit mode, or for an empty place. Click one, or hold the button and pull towards it,
which soon goes without looking. More… has all the others, as a list. Whoever wants that list at once chooses it in Edit, Settings, Look.

F3 finds any command by what you type: "bev" and Enter bevels what is selected. Each line says in which menu it is, which key it has, and below the list what it does. Other words
for it work too, as "copy" for Duplicate. What it still needs is asked for in the same field, what can't be done now is grey, and what you found lately comes first.

A small panel at the bottom left of the view has the numbers of what you did last: change the width of a bevel, the size of a new cylinder or how far something was moved, and the
step is done again with that. It stays one step to undo. F9 types in its first number, and a click on its title folds it. It goes with the next step, or when something else is selected.

Ctrl+Alt+Z, or Edit, Undo history…, lists all steps, the newest at the bottom. A click on one goes back to it, or forward again. What the AI assistant did for one request is together there,
and Take back undoes all of it. In scripts: `run edit.history`, `run edit.undo steps=5`, `run edit.change name=width value=0.2`, `run app.find text=bev`. `./run.sh commands` tests all this.

`BeeModel/ops/src/table.blood` has every command and key once; menus and scripts use them from there: `run object.move by=1,0,0` in a
`--do` script, and `run scene.list` prints the objects. `BeeUi/commands` reads them, for any app. `./run.sh editing` tests all this.
`./run.sh together` tests that editing, importing, pictures and physics work together.

## Changing the shape of an object

Tab starts edit mode on the active object, and ends it. 1, 2 and 3 choose whether clicks select vertices, edges or faces; a drag draws a
box, Shift adds, Alt with a click takes the whole loop, L all that hangs together, and Alt+Z shows and selects what is behind too.
G, R and S work on what is selected. E extrudes, I insets, Ctrl+B bevels and Ctrl+R cuts a loop, where the wheel gives more segments or
cuts and a second click ends the slide. F fills, J connects, Shift+D duplicates, P separates, X and M have menus to delete, dissolve and merge. The Mesh menu, which is
under the right button too, has the rest: sharp edges, creases, flat and smooth faces, which way faces look, and normals.

K is the knife: click by click a line is drawn over the mesh, and what it crosses is cut at once. It snaps to vertices and edges, and with Ctrl
to the middle of an edge. A line that comes back to its start inside a face cuts out that shape. The right button begins another line, Ctrl+Z takes
one click back, Enter keeps it all as one step, and the middle button turns the view meanwhile. A line that ends inside a face cuts nothing there.

O is proportional editing: what is near goes along with G, R and S, less the farther it is. The wheel changes how far, which a circle shows, and
O turns it on and off during a move too.

"Normals from faces" shades the corners around the selected faces as flat as those are, which keeps the sides of a block with round
edges flat; "Automatic normals" goes back to the shape. What was set by hand goes along with every tool and modifier that keeps the faces. `./run.sh shaping` opens a
scene to try all three with, and `./run.sh cutting` compares them with beemodelrt on random meshes.

Objects that share a mesh change together, and modifiers follow at once.
The weights of bones, seams and places in a picture go on over new faces, and through the modifiers; only Decimate and Remesh make a mesh without
seams and places, as in beemodelrt.

## Materials

Material, in Properties, has what the active object is made of: its colour, metallic, roughness, glass, coat, opacity and glow. "Made of" gives it a
material that others have too, or a new one with a name. All that is made of one material changes together, and one that nothing is made of any more is gone.

Picture puts a PNG or JPEG on it, by which its colour is multiplied, with holes where it is clear. It lies as a box, flat, around a ball, or by the mesh's own
map, which the UV editor makes; its size and turn are below. The picture becomes a part of the scene and its file.

An object can have several materials, each in a slot. In edit mode, select faces and click "New material for these faces", or put them on a slot that is there.
A Boolean gives the faces that it cuts the slot with the same material as the other object, or else the one with the same number.

In scripts: `run object.set color=1,0,0 roughness=0.2`, `run material.assign name=Oak`, `run file.texture path=wood.png`, and `run material.list`, which prints them.
`BeeModel/scene/src/paint.blood` has how they are shared. `./run.sh materials` tests all this.

## Painting

`./run.sh paint` opens a few things to paint on, with the brush in your hand and the UV editor beside the view. Everywhere else Shift+T takes the brush, or
the last tool at the left of the view. Drag on something in a view, or on its picture in the UV editor. What has no picture yet is laid flat and gets one in
its own colour. Ctrl paints with the other colour, and Shift softens. F and Shift+F change the size and the strength with the pointer, S takes the colour
under it, X swaps the two colours, and 1, 2 and 3 are Draw, Soften and Fill. The right button drops a stroke, or opens a menu; the middle one, or Alt and the
left one, turns the view. All of it is in Properties, Brush, too.

A stroke is one step to undo. The picture is kept in the scene's file, as a PNG. Several things can share one picture; "Make single" gives what is selected
its own. A very large brush on a picture of 4096 by 4096 lags behind the pointer.

In scripts: `run paint.brush color=1,0,0 radius=20`, `run paint.fill`, and `press left; move 500 400; release left`. `./run.sh painting` tests all this, and
compares strokes with beemodelrt's. The code is in `BeeModel/scene/src` (`brush`, `deep`, `stroke`, `repaint`), `BeeModel/ops/src/brush.blood` and
`BeeModel/app/src/painter.blood`.

## Sculpting

`./run.sh sculpt` opens two balls of clay, one already a face, with the brush in your hand. Everywhere else Ctrl+Tab takes it and puts it away, or the clay at
the left of the view. Drag on a shape: Ctrl goes the other way, and Shift smooths, whatever the brush is. V, C, Shift+C, I, G, K, S, Shift+T, P and M
are Draw, Clay, Crease, Inflate, Grab, Hook, Smooth, Flatten, Pinch and Mask, which keeps a part as it is; Alt+M takes the mask away. F and Shift+F change the size and the
strength with the pointer. X, Y and Z in the view's header mirror what you do. The right button drops a stroke, or opens a menu.

A shape needs enough faces. Make even (Ctrl+R) gives it a new skin of about 40,000 even squares, and Make finer (Ctrl+D) cuts each face in four. With D faces come and go
under the brush, as long as Edges says, so that there are always enough: they become triangles, and a map for a picture goes. A stroke is one step to undo. The mask isn't
in the file.

In scripts: `run sculpt.stroke kind=Hook at=0,0,1 to=0,0,2 radius=0.3 mirror=X detail=0.03`, `run sculpt.remesh size=0.05`. `./run.sh sculpting` tests all this and the
weights of bones, and compares strokes with beemodelrt's. The code is in `BeeModel/scene/src/clay.blood`, `BeeModel/ops/src/sculpt.blood` and `BeeModel/app/src/chisel.blood`.

## Materials made of nodes

`./run.sh nodes` opens nine things whose materials are nets of nodes: bricks, wood, marble, rust and more, with the node editor below the view. For any
other scene, View, With the node editor shows it. Select an object and click one of the nets that are ready, or "Use nodes" for an empty one.
Nodes under Material in Properties does the same.

Drag from a dot to another one to link them, or into the empty to choose a new node there. Drag a number to change it. Shift+A adds a node, Shift+D copies the
chosen ones, X deletes them and Home shows all. The view follows while you drag, in Material and in Rendered, and F12's pictures show the same.
All of it can be undone, and is kept in the file as beemodelrt keeps it, so the two open each other's.

In scripts: `run node.use name=Bricks`, `run node.add kind=Noise to=0`, `run node.set`, `run node.link`, `run node.list`. `BeeModel/scene/src/nodes.blood` has the nodes,
and `tape.blood` how a net is run for each place of a surface. `./run.sh weaving` tests all this, and compares 4,000 random nets with what beemodelrt makes of
them, which needs `rustc` and a checkout of beemodelrt; `./run.sh weaving quick` leaves that out.

## Unwrapping, and the UV editor

View, Layout, With the UV editor puts it beside the view. It shows how the faces of the active object lie on its picture. U, or Object, Unwrap, unwraps: along
the seams, in patches that need none, or as seen from a box, a cylinder, a ball or the view; in edit mode only the faces that are selected.
Seams are cut in edit mode: select edges, then Shift+S, and Alt+S takes them away. They are red in the view. "Seams where it bends" marks every sharp edge.

In the UV editor 1, 2, 3 and 4 choose places, lines, faces or whole islands. G, R and S and the tools move, turn and scale them as in the view, which
follows. P packs the islands, W joins corners, and Home shows all of it. The right button has the rest. The two buttons after the levels show how far
the picture is stretched, in colours, and put test squares on the mesh. What the map is like is said below it.

In scripts: `run uv.unwrap`, `run uv.project from=Box`, `run uv.told`. `./run.sh uv` tests all this, and `./run.sh unwrapping` lays 1,620 random
meshes flat here and in beemodelrt and compares them; like the next one, it needs `rustc` and a checkout of beemodelrt.

## Modifiers

What an object goes through before it is shown; its own mesh stays as it is. `BeeModel/scene/src/modify.blood` has the table
of them. There are Mirror, Array, Solidify, Subdivision, Bevel, Boolean, Decimate, Remesh and Smooth by angle, Skeleton,
which Bones below is about, Fur, which has a part of its own below, and Cloth, Soft body, Particles and Liquid, which Physics below is about. Select an object, and
Modifiers in Properties has them. File, Save keeps what was changed.

Boolean cuts an object with another one, joins the two, or leaves what they share: choose the other one under it, and hide
that with the eye in the list of objects. Round edges rounds the edges where the two meet, or fills them up where they are
joined, with a radius in metres; Cut off straight makes a slant of it. Where there is no room for that the edges stay sharp, and
it says why. Between flat sides, cylinders and the like that meet squarely they are exact in STEP files too: `./run.sh rounds`.

`./run.sh modifiers` runs four thousand stacks of them here and in beemodelrt and compares what they make. It needs `rustc`
and a checkout of beemodelrt beside this one.

### Bending whole things

`./run.sh bend` opens a house that dances while its door, windows and roof go along, a lamp that bows, posts that are twisted, made thin, leant and made uneven, and a car in a
cage. Space plays it.

Select an object, and Object, Bend all of it. What hangs on it, and whatever else is selected, goes along. Modifiers in Properties then has Deform, with its Way (Bend, Twist,
Taper, Lean or Noise), along which of its own axes, the angle, and from where to where: beyond that it goes on straight. From end to end fits it to the shape. What has too few
points to bend gets more, in even slices, and only as it is shown. The others have a Deform with "Along with" the first, so there is one place to change it. The dot
behind the angle (of Taper behind the end, of Noise behind how uneven) makes keys, so a film can bend things.

Put a cage around it, in the same menu, puts a net of points around one thing or several. Tab, and drag them: what is in it goes along, smoothly. Properties, Cage has how many
there are along each side, and Straight again.

### Shapes that flow into each other

`./run.sh flow` opens somebody made of thirteen basic shapes, the same as one smooth skin, and a third one that walks.

Select the parts and the body last, and Object, Flow together. Each part has to be closed and to reach into another one. The result is one closed skin of even squares, round
where the parts meet, and each part keeps its colour. The parts are still there, in the Outliner: select one and move it, and the skin follows while you drag. Flow together in
Properties, Modifiers has "Flows over", how round it is, and Size, that of the squares; the first one's counts for all. Smaller squares show more and take longer.

To let it walk, apply the modifiers and use Put bones in, if it stands with its arms stretched out to the sides. An assistant does all that with `object.flow name=Bob
round=0.06 done=true`, `character.bones name=Bob` and `action.add who=Bob act=Walk`. Not yet: colours that blend where parts meet.

### Gears, bolts and nuts

`./run.sh gears` opens a motor that turns four gears by physics alone, and a nut that goes down a bolt.

Add, Machine part… has them, with sizes in millimetres, as they are sold: a first gear is 52 mm wide, and Num . shows it from near. Properties, Modifiers has its teeth, module
(how large the teeth are), height, bore and play. All gears of one module fit each other, also those of 6 teeth, which are hollowed at the foot for it. "Gear that fits the
selected one" puts another one beside it with its teeth in the gaps. When you change how many teeth it has, place it again: `object.gear name=Small teeth=18 with=Large side=90`.

To let them turn: each gets physics, Active, and a hinge to the world along its axis, and one of the hinges a speed and a force. Each tooth is a solid of its own there.

A bolt, a nut and a rod have a metric thread of the usual pitch: 8 wide is M8. Room is how far the faces of a nut are from those of its bolt: 0.2 mm suits most 3D printers. Export them
as STL with × 1000. A tap is what a Boolean takes out of something for a bolt to go in. In STEP files the bore of a gear is a true cylinder; threads are made of flat faces there.
In physics a bolt is a plain pin and a nut a ring: they don't screw. Not yet: helical and bevel gears, racks, and other threads than metric ones.

In scripts: `run object.gear name=Large teeth=24 module=2 height=8 bore=5`, `run object.gear name=Small teeth=12 with=Large side=90`,
`run object.thread kind=Bolt name=Bolt wide=8 long=25`, `run object.thread kind=Nut with=Bolt along=10 room=0.2`.

### Grass, flowers and stones on a hill

`./run.sh meadow` opens a hill with 10,000 tufts of grass, 900 flowers, rocks and birches, a bench, and Mika, for whom a way stays free.

Select the ground, and Object, Scatter on it has grass, flowers, mushrooms, rocks, bushes and trees from the library. To scatter something of your own, select it, then the ground with Shift,
and choose "What else is selected"; what hangs on it goes along. Properties, Modifiers, Scatter has how many there are, how different in size and turn, how upright they are, where it
is too steep for them, on which material of the ground, how far from each other, and the seed, which puts them elsewhere. Several things can share one ground.

Nothing grows through a bench, a house or a path: a copy only stands where it has room. Nothing grows either where somebody walks by an action. What moves isn't in the way. Small flowers do
grow under a bench that is high enough.

Where a wind blows, as in this sample, grass and flowers bend with it, and waves go over the meadow. Sway, in Modifiers, Scatter, says how much: 1 is as grass does, 0 not at all, and things without stalks stand still from the start.

All copies share one mesh, so 10,000 of them turn smoothly in the view, and a file keeps only the numbers. GLB and USDZ files have the mesh once too; OBJ, STL, STEP and 3MF files have each copy in full.
Apply, in Modifiers, makes an object of each copy, to move it by itself. Not yet: painting where they grow, and several things in one Scatter.

In scripts: `run object.scatter on=Meadow like="Tall grass" count=10000`, `run object.scatter on=Meadow what=Stone count=50 upright=0 sizes=0.6`. `run object.scatter on=Meadow count=500` changes the last one.

### Bending by commands

In scripts: `run object.deform name=House way=Bend angle=40`, `run modifier.set name=House index=1 angle=-20`, `run key.insert what=Bend name=House frame=25 value=30`,
`run object.cage name=Car points=4,2,3`, `run cage.move name="Car cage" at=4,0,3 by=0,0,0.3`. `./run.sh modelling` tests all this.

## Pictures

F12 makes a picture of the scene, seen through its camera, or as the view shows it when there is none. It appears at once and gets finer while
you watch; Escape or F12 goes back to the model, and F11 shows the last one again. The wheel zooms and a drag moves it. Render in Properties has its size,
how many rays each point gets, taking noise out, brightness, colours and the light all around: they belong to the scene, so undo and Save cover
them. Save there writes a PNG. `./run.sh render` starts with a scene that has lights, glass and metal.

Made by says who follows the rays: the graphics card, if it can, or all cores of the processor; without a choice it is whichever is faster. Both make the
same picture. Sky, under Light all around, puts a photograph around the scene for its light: `.hdr` and `.exr` files have the most of that. Sky turn turns it.

The menu Add has lights and cameras, and Properties has their values. 0 looks through the camera and back, and Ctrl+Alt+0 puts it where you look from, or
makes one there.

Make a film…, in the menu Render or beside the picture, makes a picture of each frame of the timeline, or of the shots of a film, with all that falls and moves. By how its name ends it becomes
an MP4, WebM, GIF or MKV, for which `ffmpeg` has to be installed, or with `.png` a folder of numbered pictures. Stop keeps what there is, and such a folder goes on
where it was stopped, as does a film of shots. In a script that is `run render.film path=~/x.mp4 start=1 end=50`, and `render.start device=GPU` or `CPU` says who makes a picture.

`BeeModel/render` follows the rays on the processor, and `BeeModel/view` has the graphics card do it.
`./run.sh rendering` makes the same pictures here and in beemodelrt and compares them, which needs `rustc` and a checkout of beemodelrt beside
this one; `./run.sh rendering quick` tests the rest.

## Animation

`./run.sh moving` opens a scene to try it with, and the Timeline below the view; the menu Animation shows that for any scene. Select an object, press I
to put a key for its place, rotation and size at this frame, go to another frame, move it, and press I again: Space plays it. K asks for other values, such as a
colour. The mark behind a value in Properties shows whether it has keys, and a click makes one here or takes it away. With auto key, the red dot in
the Timeline, whatever you move or set gets a key by itself. Up and Down go from key to key.

In the Timeline a drag in the numbers goes through time, and keys are dragged, or selected with a box. G moves them, S scales them about this frame, Shift+D
copies and X deletes. T says how it goes on to the next key (it jumps, goes evenly or gently), V what its handles are like, and Shift+E what comes before the first key
and after the last, such as the same again. The right button has a menu of all that. Ctrl+Tab shows the same keys as curves, whose handles can be dragged while the
view follows. What has keys pushes what falls. `./run.sh timeline` tests it.

Render, Make a film… makes a film of it: see Pictures.

### Along a path

`./run.sh path` opens a square where a car winds around cones, a camera goes along on a path of its own and keeps its eye on the car, a paper plane leans into its bends, and somebody walks around a table. Space plays it. None of them has a key, but for the walker, whose action makes them.

A path is a line through points. The menu Add has an open one and a round one, and shows their points right away; later Tab does. A point is dragged in the view, along the ground, and up or down after Z. E adds another one, Ctrl+R puts one between each two, X deletes, F closes the path or opens it, and Alt+N turns its way around. A path can hang on something else, and move.

Select something and a path, and choose Go along a path in the menu Object. Where it is at each frame is worked out from the path, and no keys are made: what is moved of the path moves all at once, also while it plays. Properties, Object, Along a path has the frames, how long it speeds up and slows down, from which part of the path to which, where it faces, what it looks at, how much it leans into bends, and how far beside, above or behind it is. The front of a shape is its side -Y; Turn is for others. By script something can go along several paths one after another, with `more=true`.

Characters walk there on their own feet: give Walk, Run or Sneak the path to go to, in the Actions. They go to where it begins first, or to the nearest point of a round one and once around.

Turn its wheels, in the menu Object, makes the wheels of a car objects of their own, which turn by how far it goes, along a path or by keys. It finds what is round, upright and on the ground.

In a script that is `run object.add kind=Path name=Road points="0,4,0 1,0,0 0,-4,0"`, `run object.follow name=Car path=Road ease=0.2 bank=0.5`, `run object.follow name=Camera path=Rail look=Car`, `run path.point name=Road index=2 at=2,0,0` or `run action.add who=Mika act=Walk to=Road`. `./run.sh driving` tests all this.

## Films of shots

`./run.sh film` opens a small film to try it with: a bee, its friend, two sets and four shots. For any scene, View, With the Film shows the shots below the view.

A film is one `.bee` file. Its characters and sets are folders of the Outliner: the right button on one there, or the tab Film of Properties, makes one of a folder or of
what is selected. So a character is there once, and a change to it shows in every shot. The tab has the title, too, and the values of the shot that
is looked at.

A shot is some frames of the scene, seen by a camera, with one of the sets, and without those who aren't in it. Two shots can show the same frames from two sides, and their
order in the film doesn't have to be that of the scene. From this view adds one with a camera where you look from, and Add shot one that goes on where the last ended. In
the Film a click looks at a shot, a drag moves it, a drag of its end makes it longer or shorter, and the lines below it say who is in it. C cuts it in two before the frame
that is shown, and X takes it out; its camera and all that is in it stay. While a shot is looked at, the view, F12 and Space show only that shot. Shift+Space plays all of
the film, and Shot, All of the scene goes back to everything.

`./run.sh script` opens the same film with its script beside it; elsewhere it is View, With the script. On top is the idea: type what the film is about and how many seconds
it should last, and Write the script has the assistant write the story, who is in it and the shots, each with what happens and what is said. That needs
[Claude Code](https://claude.com/claude-code), signed in, as the assistant does. All of it is one step to undo, and all of it can be typed in and changed. Change it, below the idea,
asks for a change in your own words. What touches something of yours comes as a proposal: the page then shows the script with the changes marked, until you accept or reject it.
Each line belongs to a shot, and to a character or the narrator; how it is said stands in brackets before it. A shot that is too short for its lines says so, and a click makes
it as long as they take. The characters and sets of a script are empty folders at first, "still to be made". In a script of the window that is `run script.write`,
`run script.ask text="…"`, and `run film.script` prints it.

### Characters

`./run.sh characters` opens a scene with all characters of the library, who move alike: Space plays it. View, With the library shows the library beside any scene, and so does
Add, Character…. There are eleven to begin with, of which two are on four legs and one is a bird. Click one, give it a name, a height and colours, and Add to the film puts it on the floor, beside whoever is there. Who is "still to be made" in a script can
be chosen from the library too, with the button at their name on the script page or on the page Film of Properties.

Every character is a folder of the Outliner with the same seventeen bones: Root, Hip, Chest, Neck and Head, and Arm, Forearm, Hand, Thigh, Shin and Foot with `.L` or `.R`, each behind
the name, as in `Mika Arm.L`. In rest it stands with its arms to the sides and looks along -Y, so the same turn of the same bone looks alike on all of them.

Save, below the pictures, keeps the character that is selected, with its bones and materials, for other films. Each is a `.bee` file in `~/.local/share/beemodel-blood/characters`,
or in the folder that `BEE_CHARACTERS` names; those files can be opened, copied and given away. Take out of the library moves one to the folder `taken out` there. For a figure of your
own, select its shapes and click Put bones in what is selected: its bones are guessed from its size, and can be moved after that. In a script of the window that is
`run character.add like=Miso name=Tom height=1.2 top=0.1,0.3,0.8`, `run character.list`, `run character.bones name=Tom`, `run character.save`, which takes its keys along with `moves=true`, and `run view.bones`, which hides the
bones or shows them. `./run.sh casting` tests all this.

### Characters from a drawing

`./run.sh robin` opens a boy beside the drawing that he is from: he walks, waves, talks and jumps. To make somebody of your own, View, With the library, and From a drawing… below the pictures. Choose a PNG or JPEG of one whole figure on an empty ground, give a
name and a height, and say what to do about the face: As drawn leaves it, A mouth that moves puts one over it that can speak, and A new one has eyes and brows too. Best is a figure on two legs that looks at you, with the arms a little away from the body and, for a new mouth, none
drawn. Quick, under Detail, takes less time and less memory of the graphics card. It takes some minutes, in which you can go on, and then they are in the library and in the film, with the standard bones.

The programs for it have to be fetched once: `./run.sh get-drawing`, 17.7 GB, or `./run.sh get-drawing small`, 11.2 GB. They are Microsoft's TRELLIS.2, run by [trellis.cpp](https://github.com/pwilkin/trellis.cpp), which makes the body, and SkinTokens, run by
[skin-tokens.cpp](https://github.com/localai-org/skin-tokens.cpp), which finds the bones. Both are built on your computer, and want git, CMake, Ninja, a C++ compiler and what Vulkan programs are built with; the script says what is missing, and tries both with the drawing of the boy. They need a
graphics card: the maker of trellis.cpp names cards with 16 GB for full detail. Nothing of a drawing leaves your computer.

TRELLIS.2, SkinTokens and BiRefNet, which cuts the figure out, are under the MIT licence, and DINOv3, which looks at the picture, under Meta's DINOv3 License. None of them forbids films that earn money, or claims anything of what is made. A drawing by somebody else still needs their permission. The
body of the boy in the sample was made by a stand-in, `tools/fake_drawing.py`, from round shapes, so he shows what BeeModel does with a body, and not how good the real ones are.

In a script of the window that is `run character.draw path=robin.png name=Robin height=1.2 detail=Fine face=Mouth`, and `run character.draw_stop`. `./run.sh portraying` tests all this with the stand-in.

Somebody from another program, as a GLB file with bones of any names, can act too: import it, select its body, and Put bones in what is selected gives it the standard bones in the places of its own. That works for whoever stands on two legs, with two arms.

### Sets and props

`./run.sh sets` opens a little film, "Where is Teddy?", through a kitchen, a street and a forest of the library, which is beside it: Shift+Space plays it. View, With the library and
Add, Set… or Prop… show the library beside any scene. Click a set and Add to the film: it comes as a folder of the Outliner, beside the sets that are there, as each shot shows only its own.
It is open along -Y, where the cameras stand, has its own lights, and three empties mark free places on its floor: `Kitchen Middle`, `Kitchen Left spot` and `Kitchen Right spot`. The first set
of a film also gives it its light from all around, unless you changed that already; the sky of a street or a forest goes before that of a room. A set that is "still to be made" in a script is chosen with the button at its name.

A prop is a single object, or a group, with its foot at its place, looking along -Y. Give it a name, a height and a colour, and put it on or beside what is selected, or into the set that is
looked at: a free place is found. Ask for something has the assistant do that, in your own words, and build what the library lacks.

Save, below the pictures, keeps a set of the film, or what is selected as a prop. They are `.bee` files in `~/.local/share/beemodel-blood/sets` and `props`, or in the folders that `BEE_SETS`
and `BEE_PROPS` name. In a script of the window that is `run set.add like=Kitchen name="Grandma's kitchen"`, `run prop.add like=Cup on="Kitchen Table" color=0.1,0.2,0.8`,
`run prop.add like=Stool beside=Mika side=Left`, `run character.add like=Mika in=Kitchen`, `run set.save name=Kitchen as=Mine`, `run prop.save name=Perch about="a stool for birds"`, and
`run set.list` and `run prop.list`. `./run.sh staging` tests all this.

### Materials, and things from the net

`./run.sh library` opens six teapots with the Library beside them, on its page Materials. Select something, click a material, and Make it of that; in the Material tab of Properties, From the library…
leads there, and Keep in the library saves the one that is shown, with its picture and its nodes. All that is your own has Its name and What it is below its picture: both can be changed, and Find goes by them.

Online looks at three free libraries: [Poly Haven](https://polyhaven.com) and [ambientCG](https://ambientcg.com), where all is CC0, and the [sample models of Khronos](https://github.com/KhronosGroup/glTF-Sample-Assets),
which each have a licence of their own. Get it into the library keeps a model as a prop, or a material, with who made it, its page and its licence: that goes into the credits of a film that has it. Textures come with 1K, and a material has its
picture and how rough it is on the whole. Nothing is asked of the net before that page is open or the assistant looks there, and it needs the program `curl`. Those libraries see what you look for, and the name and version of BeeModel. Lists and small pictures
are kept in `~/.cache/beemodel-blood/online` (or where `BEE_ONLINE` says) for a day; that folder can be deleted.

Materials of your own are `.bee` files in `~/.local/share/beemodel-blood/materials`, or in the folder that `BEE_MATERIALS` names. In a script of the window that is `run material.use like=Gold`, `run material.save name=Ruby about="red and clear"`,
`run library.list find=wood`, `run library.describe kind=Prop name=Perch about="a stool for birds" rename=Stool` and, with `BEE_ONLINE` set, `run library.online from="Poly Haven" find=chair` and `run library.get from=Khronos name=Duck`. An AI has
the tool `library`. `./run.sh shelves` tests all this, with a stand-in for the libraries on the net.

### Trees, bushes and ivy

`./run.sh trees` opens four shots: every kind round, every kind with single leaves, ivy on a wall with plants in pots, and a wood of a hundred trees. Space plays it, and the wind comes and goes.

Add, Tree or bush… grows an oak, a birch, a willow, a cherry, an apple tree, a poplar, a spruce, a palm, a hazel or rose bush or a fern. Ivy is for what is selected, and goes along with it. In the Library they are among the props, under Nature: choose the look, and Another one like it until you
like the one in the picture, which is the one that comes into the film. Round is for cartoons, Leaves has single leaves. A fern or a small tree in a Flower pot is put on the pot, and moves with it.

Each of them is an object with the modifier Tree, which makes its shape from its numbers, so a file keeps only those. Properties, Modifiers has its Kind, Look, Height in metres (of ivy how far it climbs), Seed, how many Leaves (0 is winter), Width, Leaf size and how far it may Sway. Leaves, bark, and
blossom or fruit are materials of their own. To sculpt one or to edit its points, apply the modifiers first.

A Wind of the scene (Add, Wind) has them lean and sway about their foot, each at its own pace by its seed and its place, high ones slowly. What hangs on a tree, as a nest or a swing, goes along. Only their place changes and never their shape, so a wood in the wind takes no longer to show than one that stands
still. A frame is the same whether it is played to or made by itself. Leaves don't flutter by themselves, and don't let light through yet.

In a script that is `run tree.add kind=Oak height=6 seed=3 at=2,1,0`, `run tree.add kind=Ivy on=Wall height=2.5`, `run tree.add kind=Fern on=Pot`, `run tree.set name=Oak look=Leaves leaves=0.5 color=0.9,0.5,0.1`, `run tree.again name=Oak` and `run tree.list`. `./run.sh growing` tests all this.

### Buildings with rooms behind their windows

`./run.sh buildings` opens four shots of a street of ten buildings, each made by one command: in the morning, at night, past the windows, and as a cartoon. Space plays it.

Add, Building… puts up a brick building, a canal house, a stucco house, a block of flats or an office tower. They are in the Library too, among the props for a street, with Another one like it until you like the one in the picture. Each is an object with the modifier Building: Properties, Modifiers
has its Style, Floors, Width and Depth in metres, Seed, Lit rooms (how many of them, from 0 to 1), Dirt and Shop. A file keeps only those numbers. Its walls, trim, windows, roof and door are materials of their own; those that you change by hand stay as you made them. It looks to -Y: `facing=` turns it.

The rooms aren't there. Each pane is flat, and for each of its dots BeeModel works out what a ray would meet in a room behind it: walls, a lamp, a couch, shelves, somebody. So they shift as the camera goes by, in the 3D view and in films, on the processor and on the graphics card alike. Nothing can go into them.
A street of ten took about twice as long as ten plain boxes on a processor.

Those with the light on do light what is before them, in pictures and films: final ones, drafts and those with the cartoon look. Each wall counts as one lamp, as bright as its rooms are on the whole, and only the 24 walls do that matter most in the picture, so a street at night takes about 15% longer.
The 3D view shows that light in Rendered only.

`./run.sh door` opens an evening in which Mika leaves a house by ready actions alone. Behind the door of every building is a hall with a lamp. Door, in Properties, Modifiers, says how far it is open, from 0 to 1, and can have keys. The actions Open and Close do it by hand: select the building, then Add
for Mika, Open. The hand goes to the handle and along with it as far as the arm reaches, and the door gets its keys for that by itself. Walk to a building ends at its door, where the handle is in reach: outside, or in the hall for who is in there. How much, in Properties, is how far it opens.

For a model of your own, use the ready material Rooms in the node editor on its glass: Room is how wide, deep and high each of them is in metres, and Begin where the first one begins. Its output Glow goes to the input Glow of Surface, and the Strength of the material says how bright they are. Old wall
is the other new one: streaks of rain, and dark at the foot.

In a script that is `run building.add style=Brick floors=5 width=12 seed=2 at=0,0,0`, `run building.set name=House door=1`, `run action.add who=Mika act=Open to=House`, `run building.add style=Gable beside="Brick building" side=Right`, `run building.add style=Stucco shop=true color=0.6,0.7,0.65`, `run building.set name="Brick building" floors=7 lit=0.8 dirt=0`, `run building.again`
and `run building.list`. `./run.sh building` tests all this.

### Actions

`./run.sh actions` opens three friends who meet at a bench, and all that they do is made of ready actions: Space plays it. View, With the actions shows the Actions below any scene. Each character
has a line for what all of its body does, as Walk, Sit or Dance, and two for what its arms and head do meanwhile, as Wave, Point or Nod.

The + at a name, or the right button at a frame, adds an action from there on. If something is selected the action is about that: Walk goes to it, Sit sits on it, Look looks at it. Drag a block to another time and its end
to another length; it holds on to the blocks beside it. A click shows its values in Properties, on the page Film: what it is about, how long it lasts, how they are turned in the end, which hand, how much of it, and how
many seconds it takes to blend in and out. X removes it.

Whoever goes to something goes where it is at the end of that action, also when it is moved later on. Move the Root of a character by hand, and its last way ends there. The bones have ordinary keys for all this, which are
made anew whenever an action changes; so keys that you put within an action are lost then, and those outside of it stay. Action, Turn all that … does into keys ends that, to change the keys by hand.

In a script of the window, and for the assistant, that is `run action.add who=Mika act=Walk to=Bench`, with `start`, `end` or `seconds`, `at=x,y,z` in place of `to`, `facing`, `side`, `much` and `blend`; `run action.set who=Mika id=2 …`,
`run action.remove`, `run action.home who=Mika at=0,1,0` for where the first one begins, `run action.keys` and `run action.list`. `./run.sh acting` tests all this.

### Poses

`./run.sh poses` opens three who show poses and face shapes: Mika walks by two poses and their mirror images, Nib stands like a hero, and a head from a GLB file says what it thinks of that. Space plays it.

Copy pose takes how a character stands at the frame that is shown, with its face, and Paste pose puts that on another one, or on the same one at another frame, with keys there. Whoever it is, arms and legs go where those of the other go, and the
feet stand on the ground. Paste mirrored exchanges left and right. Select some of the bones for those alone. The buttons are in Properties, Object of a character or its bones, and the same is in the menu Animation.

The library has a shelf Poses, with a picture of each: 14 that come with BeeModel, as Hero, Thinking, Cheering or Kneeling, and your own. Keep how Mika stands puts one there, for every film. Two of them are for a walk of your own: Stride at the first
frame, Passing six frames later, then both mirrored, then Stride again, and that repeated.

A pose can also be an action: Pose, in the Actions, holds it as long as its block lasts and blends with the blocks beside it. Its name, and whether it is mirrored, is in Properties.

In a script that is `run pose.copy who=Mika`, `run pose.paste who=Nib mirror=true`, `run pose.paste who=Nib name=Hero`, `run pose.save who=Mika name=Goal`, `run pose.list`, and `run action.add who=Nib act=Pose pose=Hero start=20 end=50`. `./run.sh posing` tests all this.

### Hands, feet and eyes

`./run.sh hands` opens a little story: Mika goes up some steps, takes a cup and drinks, Otto gets it from Mika's hand and puts it back on the table, and Miso comes over a hill. Space plays it.

Hold is an action beside the others: select a cup, then Add for Mika, Hold. The cup is taken soon after the start of the block, carried along through whatever Mika does meanwhile, and put down at its end. Put on, in Properties, says where: By itself is back to where it
was, or down in front; or choose a thing, and it goes on top of that. Large things are taken with both hands. If somebody else has a Hold for the same thing that begins before the first one ends, it goes from hand to hand. Drink brings it to the mouth meanwhile. Reach lays
a hand on a thing or on a shoulder. They have to stand near enough: if not, Properties says how far it is Out of reach, and a Walk before it helps.

Feet need nothing: whoever walks or stands is on what is below, up to steps half a leg high. Look, Point, Reach and Hold turn the eyes to what they are about, and Glance only the eyes.

In a script that is `run action.add who=Mika act=Hold to=Cup start=166 end=335 onto=Table`, `run action.add who=Mika act=Drink start=210`, or `run action.add who=Otto act=Glance to=Mika`. What is held gets ordinary keys while it is in a hand. `./run.sh reaching` tests all this.

### Movement from words

Where no ready action fits, write what somebody does: in the Actions, above the blocks, type `sneaks in and trips` and press Enter. A movement is made of it, and whoever the head of the Actions names does it from the frame that is shown on. `./run.sh words` opens a sample with five such movements.

The program for it has to be fetched once: `./run.sh get-motion`, 9.3 GB, or `./run.sh get-motion small`, 6.2 GB. It is NVIDIA's Kimodo, run by [kimodo.cpp](https://github.com/localai-org/kimodo.cpp), which is built on your computer, and wants git, CMake, Ninja, a C++ compiler and what Vulkan programs are built with; the script says what is missing. It works on the graphics card, or much slower on the processor, and nothing of what you write leaves your computer. It learned from English sentences, so write in English, and what one does rather than why: "limps forward, then sits down on the ground". What comes one after the other, with "then", is made as parts that go over into each other, of ten seconds at most each and thirty together.

A movement is a block as any other: drag it, change how long it takes, and give it a place or somebody to go to. Arms and head can do something else meanwhile, a hand can hold something, and the face has its moods. Steps are as long as the legs, feet that stand stay where they are, and who falls stays down until the next action. Properties has the words, and Another way makes the same once more, otherwise. Each movement is kept in the .bee file, so the film plays on any computer, also without Kimodo.

In a script it is `run action.add who=Mika act=Do words="sneaks in and trips"` and `run action.again who=Mika id=3`; the assistant has both. `./run.sh wording` tests all this with a stand-in for the program. Kimodo's model is under the NVIDIA Open Model License: films with it may earn money, and NVIDIA claims nothing of what it makes. What reads the words is Built with Meta Llama 3, under the Meta Llama 3 Community License.

### Cameras by name

`./run.sh camera` opens a little film of eight shots, each with a camera that was asked for by its name. Look at a shot, and Camera, in the head of the Film, gives it another one: a wide, full or medium shot, a close-up or an extreme one, over the shoulder, all together, or through the eyes of somebody. The same menu says how it moves: it stands still, follows, pans, moves in or out, goes around, or goes up.

Properties, Film, Shot says whom it shows, and past whom; to whom a pan turns; and from which side, how high, and with how much room. To show a thing, select it first. The camera finds a place where nothing is in the way, and goes along when somebody does something else, until you move it by hand.

In a script that is `run shot.camera name=Crumbs view=Shoulder who=Mika over=Otto`, `run shot.camera view=Close-up who=Otto to=Miso` for a pan, or `run shot.camera view=Full who=Miso move=Follow`. `./run.sh shooting` tests all this.

`./run.sh titles` opens the film about the last cookie with words in its pictures. Text, in the head of the Film, has it all: a title before the film, credits after it, and words between two shots, each on a card of its own; a title or a text in the shot that is looked at; and what is said, as subtitles, in balloons, or both. A card is a shot too, so it can be moved, made longer and taken out like one, but it takes no time from the scene.

Properties, Film, has what is said and how large the letters are for the whole film. For a shot it has the same, and each text with its words, colour, size and place, how it comes, after how many seconds and for how long. A line that begins with `# ` is a heading. A title without words is that of the film, and credits without words name who plays in it and whose work is in it. Words are put on after a shot is drawn, so a film with other words is made in seconds.

In a script that is `run text.add kind=Title card=Night look=Rays`, `run text.add kind=Text words="The End" place=Bottom`, `run text.add kind=Credits card=Night` or `run film.text said=Balloons`. `./run.sh titling` tests all this.

### Versions of a shot

`./run.sh versions` opens a short film in which one shot has three versions: from afar, close, and with a jump for joy. View, With the versions (or Compare its versions in the menu Shot, in the Film) shows all versions of the shot that is looked at side by side. They play in
step: Space, or the button in the head, plays them, and the bar above them goes through all at once. Use, or a click on a picture, takes that version into the film; Keep only keeps that one and drops the others, and Ctrl+Z brings them back.

Another version keeps the shot as it is and begins one more, which is the same at first. What you change in the shot then is only in the new one: its camera and how that moves, its length, what is said and written, who is in it, and what the characters do. What has no keys
and no actions in the shot, as a table, is the same in all versions, and so are its name and its place in the film. A version that is longer makes what comes after it later. Each can have a name and a note on what is special in it. A shot can have twenty.

The scene and the film always have the version in use, and only that one is rendered. The others are kept beside it, in the .bee file too. Pictures on the page are made by the graphics card, a few at a time, and get smoother while they play.

Ask the assistant, on the same page, for other ways: "from below, and closer". It makes each as a version, with a note, and looks at all of them in one picture. In a script that is `run version.add name=Crumbs as=Close note="We see the face"`, `run version.use version=Close`,
`run version.keep version=Close`, `run version.list` and `run app.compare seconds=1.5`. `./run.sh comparing` tests all this.

### Checking the shots

`./run.sh mistakes` opens a little film with a mistake in each shot but the first. Check, in the head of the Film, looks all shots through and marks them: a foot in the floor or in a thing, somebody above the floor, a face that is hidden, turned away, too small or outside the picture, a head that the edge cuts off. Properties, Film, Shot says it in words, with measures, and goes to the frame where it is worst.

Repair puts right what was found, as one step to undo: it raises or lowers somebody, bends a leg, or moves the camera as little as it can. Ask the assistant has the AI do it. It gets the same measures by its tool `check`, with a picture of each shot, and so also sees what can't be measured. Only who speaks in a shot, or is named in its description, has to be seen in it.

In a script that is `run shot.check all=true` and `run shot.repair all=true`, or `name=One` for one shot. `./run.sh checking` tests all this.

### Squash, stretch and timing

`./run.sh squash` shows two who jump, run and dance, and two balls: the blue ones move as usual, and the red ones as in a drawn cartoon. Space plays it, with a new drawing at every second frame.

Properties, Film, Cartoon movement has both for all of the film. Drawing says for how many frames each drawing stays; a shot can have its own. Squash and stretch turns that on for all that jumps, walks, runs, sneaks, sits, dances, falls or moves by keys. Each action and each
thing has its own Squash besides: 0 is none, 1 usual, and 2 wild. Of characters it becomes ordinary keys of the size of their bone Root; things keep their size, and are only shown otherwise. When nothing plays, every frame is shown as it is, and not the drawing that would stay there.

In a script that is `run film.motion squash=1 every=2`, `run action.set who=Mika id=2 squash=1.5`, `run object.set name=Ball squash=1`, or `run shot.set name=One every=1`. `./run.sh squashing` tests all this.

### Animals on four legs, and birds

`./run.sh animals` opens a film made with commands only: a dog walks up to a child and sits down, a horse goes by behind a fence, and a bird takes a turn through the air from its branch to a hand, and stays there. Space plays it.

Bruno the dog, Juno the horse and Kiki the bird are in the library. They have standard bones as the others do, with names of their own: an animal has `Foreleg`, `Foreshin` and `Forefoot` where somebody on two legs has `Arm`, `Forearm` and `Hand`, and a bird has `Wing`, `Forewing` and `Wingtip`. Which body somebody has follows from that, and so which actions fit. On four legs that is Stand, Walk, Run, Sneak, Turn, Jump, Sit, Nod, Shake, Look, Talk and Glance; a bird has Fly, Glide and Land, and neither sneaks nor sits. Faces and speech are for all.

Fly and Glide go to a place, to somebody, or on top of a thing, and come down there. If another of them or Land begins where one ends, the bird goes on through the air. Land stays on what it is about as long as it lasts, and goes along with it. For a hand that is the bone: `run action.add who=Kiki act=Land to="Nora Hand.R" seconds=6`, while `run action.add who=Nora act=Reach at=0.1,-0.1,1 side=Right seconds=8` holds it out. To a character it goes on the shoulder.

An animal of your own gets its bones with the same button as anybody: it has to look along -Y and stand, and a bird has to have its wings stretched out. `run character.bones name=Rex body=Four` says what it is if that is guessed wrong. `./run.sh creatures` tests all this. The code is in `kinds.blood`, `beasts.blood`, `birds.blood` and `creatures.blood` of `BeeModel/scene/src`.

### Tails, ears and scarves that swing along

`./run.sh swing` shows a woman with long hair, a cat, a rabbit and a robot who walk, turn, run and jump, and then stand in a wind. Ears, tail, hair, scarf and the lamp on a spring follow by themselves, a little later. Space plays it.

They have bones of their own beside the standard ones, so every action fits as before. How those swing isn't kept as keys: it follows from how the body moved in the five seconds before, so each frame is the same whether the film plays or that frame is rendered alone, on whatever computer.

Properties, Film, Swinging along changes it for a part of who is selected, or of all. How much says how far it swings, Stiffness how fast it comes back, Damping how soon it rests, and Limp whether it keeps its shape as a tail does or hangs down as cloth. Bones that you made can swing too, and a shape that is fixed to a bone, as a braid, gets bones along it with one command.

In a script that is `run bone.swing name="Miso Tail" stiff=2 much=1.5`, `run bone.swing name=Miso on=false`, `run bone.along name=Braid bones=4`, or `run bone.swings` for a list. `./run.sh swinging` tests all this.

### Motion blur

`./run.sh blur` opens a little film of fast things: the same moment sharp and with motion blur, a camera that runs along, drawings on every second frame, and a camera that swings round. Render, Make a film… makes it, and F12 a picture of the moment that is shown.

Motion blur, in Properties, Film, Cartoon movement, smears what is fast, as a film camera does while its shutter is open: None, A little, Usual or Strong. Each shot has its own there too. It is in films and in pictures, but not in the view. Usual has the shutter open for half the time from one frame to the next, and Strong for all of it. Characters, things, what falls or flows, shadows, lines of ink and moving cameras are all smeared along the way that they go. A drawing that stays for two frames is smeared as far as it goes until the next one.

In a script that is `run film.motion blur=1`, or `run shot.set name=One blur=0.5`, where 0 is none and -1 is as in all of the film. `./run.sh blurring` tests all this.

### Faces

`./run.sh faces` opens a little film in which three characters talk. In the Actions each character has two more lines, for its face: moods, blinking and winking, and what it says. The + at a name adds them. Say has
its words in Properties, and the mouth follows how they are written; what stands in brackets, as (whispers), isn't said. How much is how far the mouth opens, or how strong a mood is.

With lines in the script, Say all the lines on the script page does it for every shot; in a script of the window that is `run shot.speak all=true`. After a line is changed, do it again: it takes the place of what was said in that shot.

Follow a voice takes a WAV file, plain PCM as any program for sound writes, and the mouth opens as the voice gets louder. With the words given as well it goes through their sounds in that time. Rhubarb Lip Sync finds the mouth shapes in a
recording more exactly; its TSV or JSON file can be chosen in the same place: `run file.voice path=hello.wav who=Mika start=48 words="Hello"`. It is heard with the film, too.

What holds a face together is its Expression, an object on the head with twelve values. Select it, or a part of the face, for the sliders in Properties, or say `run face.set who=Mika mood=Happy` or `open=0.5 smile=1`, and `key=true` for a
key at this frame. While an action has the face, the sliders say how it looks between the actions. `run face.give` puts a face on a character without a moving one, or with `on=Ball` on anything. `./run.sh talking` tests all this.

A character from a GLB or VRM file brings its own face shapes, as jawOpen or Fcl_MTH_A. Those that BeeModel knows by name, its own and those of ARKit, VRM, VRoid and MMD, and those of which a VRM file says what they are for, follow an Expression, so moods, blinking and
Say work at once. Select the mesh: Properties, Object, Shapes has a slider for each, which can have keys. What they mean has a list beside each one, for names that say nothing: choose there which is the open mouth and which the shut eye. In a script that
is `run shape.list on=Ada`, and `run shape.set on=Ada name="Key 7" means=Open strength=0.8` or `much=0.5 key=true`. The shapes stay with the mesh when it is changed, and go out with it as GLB again.

### Voices and sound

`./run.sh voices` opens the same film to be heard: Shift+Space plays it. Its lines are spoken already. To have others spoken, `./run.sh get-voices` fetches Sherpa-ONNX and the voices of Kokoro 1.0 once (both Apache 2.0; 0.4 GB, or 0.2 GB
with `small`) into `~/.local/share/beemodel-blood/voices`. They work on the processor, without a network, and need a few seconds for each line.

Say all the lines on the script page then speaks them, or `run voice.speak all=true`: with the voice of whom says it, and with a longer shot where there isn't enough time. In Properties, Film, are the voices of the characters and the
narrator, with their pitch, pace and loudness: `run voice.set who=Otto name=George pitch=-2`, and `voice.list` tells all voices. Speak anew is for lines that were spoken before that.

Which program speaks is chosen in Edit, Settings, Sound, or with `run app.speech with=Atlas`, and is kept for all films. It holds for everybody whose voice nobody chose yet, and was heard yet; Use it for everybody in this film changes the others too (`run voice.all with=Atlas`).

- **Kokoro 1.0**, the usual one: forty voices, which sound the most natural.
- **Supertonic 3**: ten voices, and each speaks all 31 languages. `./run.sh get-voices languages`
- **Atlas TTS**: one small English voice, which BeeModel makes higher or lower for each character. A line is done at once. `./run.sh get-voices atlas` fetches it from [Hugging Face](https://huggingface.co/devpatel19/atlas-tts), 10 MB, Apache 2.0; it needs an x86-64 processor with AVX2. In other languages Supertonic speaks.

The + at Sounds in the Actions, and at Music in the Film, takes a file: `run file.sound path=door.wav start=48`, or `track=Film` for music, which goes on over the cuts. WAV files need nothing else, and MP3, OGG, FLAC and M4A need ffmpeg.
Their blocks can be dragged, made shorter and removed with X; loudness and fading are in Properties. It is heard through PulseAudio or PipeWire, or else ALSA. `./run.sh sounding` tests all this.

### Music and songs made of words

The + at Music in the Film also has Make music…: say what it is like, as "sneaky, pizzicato strings, clarinet, slow", or begin with one of eight moods. Write what is sung for a song, with a / after each line, or leave that empty. It is made while you go on working, for the whole film or the
shot that is shown, and lies in the line Music then. Another like it, among its values in Properties, makes a new one in its place, and Ctrl+Z brings the old one back. By commands: `run music.make words="calm piano" start=1 seconds=20`, with `sung="[verse] / Oh cookie / where are you"` for a song, and `music.stop`.
The assistant can do it too.

[GroovaMusic](https://github.com/inclusionAI/GroovaMusic) of Ant Group makes it, on your own computer. `./run.sh get-music` fetches it once into `~/.local/share/beemodel-blood/music`: 16 GB, and 19 GB on the disk. It needs Linux on an x86-64 processor, and a graphics card of NVIDIA with 8 GB free. Without one it
works too, but takes about a minute and a half for each second of music, and 16 GB of memory.

**Its licence is for academic research that earns nothing.** To use it for your films you need the permission of Ant Group. If you have that, tick I have Ant Group's permission in the form: new music is listed as used with permission then. Otherwise the list of sources says that it isn't for publishing. As with all
music made by an AI, YouTube wants to be told.

### Other languages

`./run.sh languages` opens the film about the last cookie in English, Dutch, French and German. Click a language on the page at the left, and the film is in it: what is said and heard, its title, and what is written in its pictures. View, With the languages, opens that page for any film.

To begin with your own: Add a language, and then give each line its words, below the ones that it is from. Translate it asks the assistant for all that is missing. Have it spoken says all lines with the voices that are chosen on the page. They come with `./run.sh get-voices languages` (Supertonic 3, 0.13 GB beside Sherpa-ONNX):
ten voices, each of which speaks all 31 languages. What they say may be used in films that earn money, and it has to be told that a computer made it, which the credits do. Made in says which language you wrote the film in, if that isn't English.

The pictures, the music, and what everybody does belong to all languages. Only the lines move: where a language needs more time a shot gets longer, and it is as it was when you go back. What you change while another language is shown is in that one, and a new shot or line is in both. When a line changes later, its translations
stay, and the page says that they are from older words. BeeModel's letters for the picture have no Greek, Arabic, Hindi, Japanese, Korean or Vietnamese; the subtitles for YouTube have all.

In a script that is `run language.add name=Dutch`, `run language.tell name=Dutch shot=Crumbs line=1 words="Er zitten kruimels in je snor!"`, `run language.speak name=Dutch`, `run language.show name=Dutch` and `run language.list name=Dutch`. `./run.sh translating` tests all this.

### Upright and square

Language and shape, in the head of the Film, or Shape in Properties, Render, makes the picture Upright for a phone, or Square. A camera that was asked for by name is put anew, so that it shows the same people. A camera that you put there yourself stays where it is: the shot shows the part of its picture with those who speak in it. Properties, Film, Shot then has
Part to the right, Part upwards and Room for it. Where such a camera looks from afar, more of the ceiling and the floor is seen, so look through the shots once. Back to Wide, all is as it was.

A film can have another language or shape than the window shows: Language and Shape are on the page for a film, and in the part for YouTube. In a script: `run render.film path=~/koek.mp4 language=Dutch shape=Upright`, `run render.package language=Dutch`, `run render.shape to=Square`, and `run shot.part right=0.2 room=1.5`.

### Footsteps, bumps and music that makes room

`./run.sh effects` opens a little film in which Mika walks over five floors and then things fall: Shift+Space plays it. Nobody put a sound there. Whoever walks, runs, sneaks or jumps is heard when a foot comes down, by what is under it, and things are heard when they fall on something, hit each other, break, or stop all at once. BeeModel makes these sounds itself, so they are free for any film.

The names of a thing's material and of the thing itself tell what it sounds like: "Stone tiles" are stone, a "Glass vase" is glass, and what no word tells is wood. Sounds like, in Properties, Object, says it otherwise: one of eleven materials, a sound from a file, or None. Feet, at each character in Properties, Film, can be in shoes or boots, bare, or paws. Footsteps and Bumps there make all of them louder, or silent at 0. In the Actions thin lines below the sounds show when they come; those of things that fall appear once that was played.

Music in the Film gets quieter while somebody speaks, and comes back after it. Makes room, among its values in Properties, says by how much: 0 is not at all, 0.6 is usual, and 1 is silent.

In a script that is `run sound.effects steps=0.8 bumps=1.2`, `run sound.like name=Lawn as=Grass`, `run sound.like who=Mika as=Boots`, and `run sound.set id=3 room=0.5`. `./run.sh stepping` tests all this.

### A film of it

Render, Make a film… renders the shots in their order; its choice "Of" takes all frames of the scene instead. In a script that is `run render.film path=~/x.mp4`, with
`of=Scene` for the frames.

The shots go one after another, and the render page lists them under Shots. Each one is kept in a folder beside the film, `film.parts` for `film.mp4`, and at the end they are put together with the sound. Made again, only
the shots that look otherwise than before are made anew, which BeeModel sees by itself. It works the same after a stop, or when the computer was turned off: finished frames stay. "Shots that look as before", or `fresh=true`, makes all of them again. The folder can be
deleted at any time; the film doesn't need it. GIF films, numbered pictures and films of some frames (`start=`, `end=`) are made in one go, as before.

Claude can have the film made as well, in the assistant or from outside: a line at the bottom of the window says what is asked, and nothing starts before you press Make film. `./run.sh filming` tests all this.

### The cartoon look

`./run.sh cartoon` opens the film about the cookie, drawn: flat colours in three steps, and lines of ink. Shift+Space plays it, F12 makes a picture.

It belongs to a material. Properties, Material, Cartoon has Cartoon look, which gives three steps and a line; Steps, Darkest step, Ink line and Ink colour change that, and Like this for all gives all materials the same.
Render, Cartoon look for all does that for a whole scene, and takes it away again. A line is as many pixels broad as Ink line says in a picture of 1080 lines, and at most a twelfth of the thing that it is on, so that eyes and what is
far away don't turn black. The 3D view shows it in Material and Rendered. With Film on Standard in the settings of pictures, colours come out as they were chosen.

In a script that is `run material.cartoon all=true steps=3 darkest=0.35 ink=4`, `run material.cartoon all=true off=true`, or for one thing `run object.set name=Cup steps=2 ink=6 ink_color=0.2,0,0`. `./run.sh drawing` tests all this.

### Sky and sun by the time of day

`./run.sh sky` shows one day in a street, in six shots: Shift+Space plays it, and F12 makes a picture. `./run.sh cartoonsky` is the same as a cartoon.

Add, Sky puts a sky above the scene, as does Sky, By the time of day, in Properties, Render, Light all around. Hour has Dawn, Morning, Noon, Evening, Sunset and Night, and Time any other. All else follows: the colours of the sky, where the sun
or the moon stands and how it shines, and which lamps are on. Haze is 2 on a clear day and more on a dull one, and Clouds says how much of the sky they cover. Turn of the sky has the sun come from elsewhere. Time, Haze and Clouds can have keys.
A cartoon gets a sky of a few flat colours, which Look of it changes.

The sky is an object of the scene, and one in the folder of a set is there only in the shots of that set. It takes the place of a lamp of the kind Sun. Street lamps are on from before sunset, and the daylight of rooms and behind their windows is there by day; Shines, among
the values of a light, says it otherwise. In the Film each shot can have an hour of its own, among its values in Properties.

In a script that is `run render.sky time=18:30 haze=2 clouds=0.3`, `run render.sky time=Night`, `run render.sky off=true`, `run shot.set name=Home time=21:15`, `run light.set shines=At_night` and `run key.insert name=Sky what=Time value=20 frame=100`.
`./run.sh skies` tests all this.

### Fog and beams of light

`./run.sh fog` opens three shots: mist that rises, a lamp at night, and an attic with the sun in beams. F12 makes a picture of them, which shows it best.

Add, Fog lays fog over the scene, as does Fog over the scene in Properties, Render. How thick has a haze, a mist, a fog, a thick fog and smoke, and says how far one sees in each; Amount is how much of the light a metre of it takes.
Height of the fog is where it is down to a third, and 0 has it as thick everywhere, also in front of the sky. Lies at is the height of its ground. Amount, Height and Beams can have keys. In the Film each shot can have a fog of its own, among its values in Properties.

In a Final picture each ray asks at one place in the fog what comes from the sun and the sky, and at one near a lamp what comes from that. So a lamp has a halo, and things throw shadows through the fog. Light is scattered once, and fog is only seen by the camera,
also in mirrors and through glass: it takes no light from a lamp on its way to a wall. Beams is how much lamps and the sun shine in it, 1 as in the world and up to 10 for the cinema. A Draft asks fewer places and gives lamps a halo without shadows; the 3D view shows
only the haze.

In a script that is `run render.fog amount=0.02 height=3 color=0.9,0.95,1 beams=2`, `run render.fog off=true`, `run shot.set name=Attic fog=0.07` and `run key.insert name=Fog what=Amount value=0.05 frame=90`. `./run.sh fogs` tests all this.

### Pictures that look more real

`./run.sh photo` opens four shots: light in an ear, a candle and balls of jade and marble; new and worn crates; a neon sign at night; and the same as an old film. F12 makes a picture, which shows all of it.

Properties, Material, Finish is for what most made pictures lack. Like has ready ones: Skin, Wax, Marble, Milk, Jade, Leaf, Used and Clean. Light goes in says how much of the light goes into a thing and comes out elsewhere, and How far in metres, each colour its own part of that. It is Cycles' way, so a .blend file with Subsurface looks the same here. Round edges is how many metres wide an edge seems rounded: only the light on it changes, never the mesh. Smudges make the shine uneven, Dirt lies where little light gets to, and Differs by copy gives each object that shares a mesh its own brightness. A drawn material has none of these.

For a net of nodes the node Wear gives Edges, Corners and By copy, each from 0 to 1; Size is how far from an edge, in metres. Worn paint, among the ready nets, shows how it is used. Only Final pictures work out Edges and Corners, as they need rays.

Photo look in Properties, Render, is put on pictures once they are made: Glow, Dark corners, Colour fringes, Film grain and Age, each from 0 to 1, or ready ones. A film that is finished gets another look without its shots being made again. Properties, Film has Photo look for a shot of its own.

Clear background leaves out the sky, so that only what is there is in the picture. Shadow is how much of their shadow on the ground below is kept. Films take it as .webm for the web, .mov (ProRes 4444) for programs that cut films, or numbered .png; .mp4 can't. In pictures chooses who or what is there alone, and Put in a studio shows one thing on a plain ground with three soft lights and a camera that has all of it.

Focus on, in the values of a camera, keeps it sharp at somebody's eyes, and sets an f-stop if there is none.

In a script that is `run material.finish name=Box kind=Used dirt=1`, `run render.look like=Photograph glow=0.8`, `run render.look shot=Dream like=Dream`, `run render.set clear=true shadow=0.5 only=Mika`, `run render.studio name=Mika turn=20` and `run camera.set name=Camera on=Mika stop=1.4`.

### Rain, snow and storms

`./run.sh weather` opens four shots: a street in the rain, in the snow and in a storm at night, and a kitchen that stays dry. Shift+Space plays them one after the other, and F12 makes a picture.

Add, Weather has it rain over the scene, as does Weather over the scene in Properties, Render. What falls is Rain, Snow or a Storm, and Amount how much, 1 as usual. Wet ground, or Snow lies, is how wet or how white what faces up is: that is set, and doesn't come
by itself from what falls. Wind is in metres a second, and flags, hair and cloth feel it too. The sky gets clouds, and the air a little haze, unless the scene has fog. Amount and Lying can have keys. In the Film each shot can have a weather of its own, among its values in Properties.

What falls is made anew for each frame around whoever looks, near drops small and far ones larger and fewer. Each drop has its place in the world, so a camera moves through them, and a frame always looks the same. A map of how high everything is, seen from above and 80 metres
wide, says what is under a roof: there nothing falls, and nothing gets wet or white. A folder in which two things or more have a name that ends in "wall" is a room, and has a roof for the weather though it has none to be seen. A shot that shows only rooms is dry, and hears the rain muffled.
Skin gets a little wet, clothes and hair darker and darker in the rain, and white from above in the snow: after about a quarter of a minute they are as they get. In `View` and `Draft` puddles mirror only the sky; final pictures show the houses in them.

In a script that is `run render.weather kind=Snow amount=1.5 lying=0.9 wind=3 toward=90`, `run render.weather off=true`, `run shot.set name=Home weather=Storm falls=1` and `run key.insert name=Weather what=Amount value=0 frame=1`. `./run.sh weathers` tests all this.

Rain runs down the glass of windows, also those of a room that is seen from inside, as in the kitchen: drops that sit there, and some that run down and leave a wet way. That holds for glass and for the windows of the library.

`./run.sh storm` opens a night with lightning, and a walk through the snow. A storm has lightning by itself: a flash that lights the whole scene, its bolt in the sky, and the thunder, which comes 3 seconds later for each kilometre, sharp when it is near, a low roll when it is far, and muffled in a room.
Properties, Render, Weather has Lightning, how much there is, and Chance of it, a number that has it strike at other times. Each strike is the same every time. Strike at this frame puts one where the camera looks. Two are never nearer to each other than a second and a half, and one
shines up twice at most, since faster flashes are dangerous for some who see them. Until the weather is a storm, rain and snow have none.

Feet leave prints in lying snow, where each came down, worked out from what somebody does: a frame has the same ones however it is reached. Snow that goes on falling fills them again in a minute and a half. In a cartoon they are flat spots, and a bolt is a broad zigzag.

In a script that is `run render.lightning at=96 toward=110 far=700`, `run render.lightning at=96 off=true`, `run render.lightning amount=1.5 seed=4`, and `run render.lightning` tells when it strikes. Not yet: tyres and things that fall leave no prints, and wet clothes dry at once when the shot changes to one without rain.

### Solid letters

`./run.sh letters` opens two shots: a title whose letters fall one after the other and bounce, and a shop with its name above it, a number on its door, and a window that says "Fresh honey", or "Verse honing" when the film is shown in Dutch. Space plays them, and F12 makes a picture.

Add, Text puts a word in the scene, upright and to be read from the front (-Y), on the line that its letters stand on. Properties, Object, Text has its values: the words, of which Enter begins another line, the font, how high a capital letter is, how thick the letters are, how far their
edges are rounded, and the space between letters and between lines, where 1 is as the font has it. Font has Titan One, Balsamiq Sans and Liberation Sans, which come with BeeModel, then all TrueType and OpenType fonts of your computer, and Open a font… takes one from a file.
The font goes along in the .bee file, so the words can be changed where nobody has it; if its maker forbids that, only its name does, and the shapes stay. Letters that it lacks come from the other fonts of BeeModel. Letters that run into each other, as in handwriting, become one shape.

What comes of it is an ordinary mesh. After you shaped it by hand other words would undo that, so the panel has only Make it anew then. Letters apart makes an object of each letter, in a folder, which can still get another font or thickness. Let them fall does the same, and has each fall
4 frames after the one before it, from the frame that is shown; what they fall on needs physics of the kind Passive. Letters that push each other as they fall need more space between them.

If the film is in several languages, the words are in its list of what there is to translate, unless they are only a number. What you type in Properties is for the language that is shown.

In a script that is `run object.add kind=Text words="The End" high=1 thick=0.3 edges=0.03 font="Balsamiq Sans"`, `run letters.set words="Fin" space=1.1 lines=0.9 align=Left`, `run letters.apart fall=true every=4 bounce=0.5`, `run letters.fonts with=serif`, `run file.font path=my.ttf`, and
`run language.tell name=Dutch of=Letters object="The End" words="Einde"`. `./run.sh lettering` tests all this.

### Landscapes

`./run.sh land` opens five shots: somebody comes over a hill, and then a lake in the mountains, dunes, an island in the sea, and a street with hills far behind it. Shift+Space plays them, and F12 makes a picture.

Add, Landscape… makes Hills, Mountains, Dunes, an Island or a Backdrop, which is a far row of hills that is flat at its front. If the film has a set, the landscape comes around it and belongs to it, 2 cm below its lowest place, and is flat as far as the set goes;
a Backdrop comes behind it. Properties, Object, Landscape has its values. Seed: each number is another landscape, and the same numbers always give the same one. Height of it is how high its highest place is, and Hill to hill how far apart they are, 0 as fits the height.
Flat middle is for what happens there, and Lake is how wide the water behind that is from its middle to the shore. Squares is how fine the mesh is, up to 600 along its longer side.

Its colours are nodes that go by height and slope, and follow when its height changes, until you change them yourself. The mesh is an ordinary one: characters walk on it, things fall on it, and the sculpting tools shape it. After that other values would undo what you did, so the panel has only Make it anew.

In a script that is `run terrain.add kind=Hills size=200,200 height=30 seed=4`, `run terrain.add kind=Backdrop around=Street`, `run terrain.set lake=12 look=Autumn`, `run terrain.height at=12,-4`, and `run terrain.put deep=0.05`, which stands what is selected on it. `./run.sh lands` tests all this.

`./run.sh valley` opens a wooded valley: a river finds its way into a lake, and a car drives through the wood and over a bridge. Space plays it.

With a landscape selected, Properties, Object, Roads, rivers and a wood has three buttons. River… waits for a click where it begins: it goes down from there by itself, digs its bed, and ends in the lake or at the edge. Road… waits for clicks along its way, and Enter or the right button ends it:
the ground under it is made even, without what was shaped by hand beside it being lost, and where it meets a river it gets a bridge. A wood has an amount, and its kinds of trees: more grow in valleys, none on steep rock, in water or on roads.

Roads and rivers are ordinary paths: Change points moves them, and the land follows; Object, Go along a path has a car or somebody follow them; Modifiers, Road or River has how wide they are, the look of a road, and how deep a river is. Trees far away are shown in a simpler shape, so that the view turns smoothly.

In a script that is `run terrain.river from=40,60 wide=6`, `run terrain.road points="-60,0 0,10 60,5" wide=5 look=Asphalt`, or `path=Road` for a path that is there, and `run terrain.forest amount=0.5 kinds=Spruce,Birch seed=3`. The same seed gives the same wood and the same river.

### Fur, hair and grass

`./run.sh fur` opens two shots: a dog, a cat and a girl with hair on a lawn, and a plush bear and a cat on a carpet. Space plays them, and F12 makes a picture with all strands.

Select an object, and Add modifier, Fur, in Properties, Modifiers lets fur grow on it. Ready look has Fur, Plush, Grass, Carpet and Hair, each fitted to how large the object is. Below are its values: how long and how dense the strands are, how much they stand up,
stick together and curl, where they lean, and how much of them has another colour at the tips. Material slot lets it grow on one material only, and Only on top where the shape looks up, as grass does. An object can have several. The strands have the colour of the skin under them, its picture too.

Fur goes along with bones, cloth and soft bodies: each strand stays at its place on the skin, and it has the same strands in each frame, so nothing flickers. Another Seed gives others. The strands are made when they are shown, so a file keeps only the values.
A wind moves them: long and soft strands bend far, short and stiff ones little. Sway says how much, 0 not at all; plush and carpet begin with that.
The 3D view shows up to 30,000 strands on an object, and 3,500 on one that bends, which are broader for that; a picture has up to 200,000. In a cartoon the line of ink goes around the animal and not around each strand.

Measured on 4 cores of a cloud computer without a graphics card, at 1280 × 720 with 16 samples, from the command to the picture:

| Shot of `./run.sh fur` | Final, with fur | without | Draft, with fur | without |
| --- | --- | --- | --- | --- |
| On the lawn | 26 s | 8 s | 9 s | 2 s |
| On the carpet | 35 s | 12 s | 8 s | 2 s |

In a film at 960 × 540 a frame of the lawn took 15 s with fur and 4 s without, and as a draft 5.5 s and 1.5 s. While a furry dog walks in the 3D view, working out a frame took 13 ms instead of 3 ms.

In a script that is `run fur.add who=Bruno look=Fur length=0.05 tips=0.35 color=0.95,0.7,0.4`, which finds the parts of a character by itself, `run fur.add name=Lawn look=Grass top=true`, `run fur.set name=Lawn length=0.12` and `run fur.remove who=Bruno`. `./run.sh furs` tests all this.

Not yet: files for other programs leave the strands out, and where it grows can't be painted.

### Drafts

`./run.sh draft` opens that drawn film with its pictures set to Draft: F12 makes one in about a second, and Render, Film… the whole film.

Made as, in Properties, Render, Quality, is Draft or Final. Final follows every ray of light, as ever. A Draft is there sooner.
A graphics card that is fast at following rays makes it with at most 16 samples and 4 bounces, and it looks nearly like Final. Without one, or with Made by at The processor (`device=CPU`), the processor draws it without following any rays. A cartoon looks nearly the same in both, with its
steps, shadows and lines of ink, and is there about ten times sooner; motion blur and a camera's lens are in it too. What isn't a cartoon gets simpler light: shadows have hard edges, nothing is lit by what is beside it, mirrors show only the sky, and glass is
a thin pane. It is good enough to see how a film goes.

The page for a film asks for it as well, for that film alone. All frames of a film are made in one of the two ways, also by other computers that help. The shots of a draft are kept in a folder of their own, `NAME.draft.parts`, so a final film doesn't have to be made again after a draft, nor the other way round. In a script that is
`run render.set quality=Draft`, and `quality=Draft` or `Final` with `render.start`, `render.film` and `render.package` is for that one alone. `./run.sh drafting` tests all this.

### In the background

Made, on the page that Render, Make a film… opens, is In this window or In the background. In the background another program makes it, which goes on when you close BeeModel. It takes the scene as it is at that moment, so you can go on
changing it. It uses what the computer has to spare, and several films go one after another. Properties, Render, In the background lists them and says how far they are: Stop keeps the finished pictures, Go on goes on from there, also after the computer was turned
off, and Remove only takes the line away, never the film. The folder for YouTube has Make it in the background too. In a script that is `run render.leave path=~/x.mp4`, with the values of `render.film` and `youtube=true` for the folder;
`render.left` lists them, and `render.left_stop`, `render.left_again` and `render.left_forget` take the number of one.

A window isn't needed at all, nor a desktop or a graphics card:

    ./run.sh make-film scene.bee film.mp4                  # also quality=Draft, device=CPU, start=1 end=50, youtube
    ./run.sh make-film draft ~/cookie.mp4                  # one of the examples by its word

It says how far it is. Ctrl+C keeps what is finished, and the same command goes on with it. It doesn't write over a film that is there, unless with `replace=true`.

### With several computers

Other computers can help with a film of shots, on the page, in the background or in the terminal. They need a folder that all of them see, by NFS, Samba or sshfs for example, and the same version of BeeModel. Start the film into that folder, and on each other computer:

    ./run.sh help-film /shared/folder                      # the folder that the film goes into

It waits for films there, makes some of their pictures and goes on with the next film, until Ctrl+C. The first computer divides nothing and waits for nobody: each takes a picture that nobody has begun, and what a computer leaves when it is turned off, another one makes. The scene goes
along with its pictures, so a helper needs no files of yours. The film is the same as made by one. `./run.sh leaving` tests all this.

### A series

`./run.sh series` opens the film about the last cookie as the first episode of a series, with Properties, Film at the part Series. Give the next one a title and an idea, and press Begin episode 2. For any film, File, Next episode… leads there.

The new episode is a film of its own, in a file of its own: after `cookie 1.bee` the name `cookie 2.bee` is offered, and `s01e02.bee` after `s01e01.bee`. In it are the characters with their voices, the sets, the light, the look, the languages, the shape of the picture, the music, and the cards with the title and the
credits. Everybody stands where the first film began. Shots, actions, what was said and what moved are gone; only what always goes on stays, as the wings of a bee. Cameras that were made for one shot go with it, and those that you put there yourself stay. What is unticked doesn't come along.

The story of each episode is kept in short in the ones after it, so that the assistant knows what happened when it writes the next script. Write it under Story in the Script before you go on. For YouTube the name of the series and the number stand behind the title.

In a script it is `run film.next title="The red shoe" idea=".." without="Miso" cards=false music=false`, and `run film.set series="Kitchen mysteries" episode=3` says what a film is. `./run.sh episodes` tests all this.

### Ready for YouTube

`./run.sh youtube` opens the film about the cookie with these two parts of Properties, Film, in sight.

Where things come from lists the models, pictures, sounds and voices in the film, with their licences. What a file says of itself is filled in: GLB files, also those of Sketchfab, the tags of music, and the author in a Blender file.
A click opens the others, to choose a licence and say who made it. Orange is something to look at, as no licence, or one that isn't for films that earn money, and red may not be published. In a script that is
`run source.set of=Sound name=tune.mp3 by="Ann" licence="CC BY 4.0"`, `source.list` and `film.credits`. BeeModel only knows what files and you tell it; it is no legal advice.

For YouTube makes the folder: Make the folder there, Folder for YouTube… in the menu Render, or `run render.package path=~/upload`. In it are the film, `thumbnail.jpg`, `subtitles.srt`, `title.txt`, `description.txt` with the credits
below it, `credits.txt`, and `checklist.txt` with what to look at first and what YouTube will ask. Take this frame makes the frame that you look at the thumbnail. Uploading is up to you. `./run.sh publishing` tests all this.

## Bones

Bones bend a mesh. `./run.sh bones` opens a figure that walks and waves, and a worm: Space plays them. `./run.sh rig` opens skeletons that Blender made.

Add, Bone puts one in the scene, and E grows another one from its end, which hangs on it and turns with the pointer. Bones that hang on each other are a
skeleton. Put them in a shape, select that and a bone, and choose Bind to bones, in the Object menu or in Properties: which bone moves what comes by itself,
by the way through the shape. From then on R on a bone bends the shape, and I puts a key for it. Back to rest, or Alt+R and Alt+G, put bones back to where they were when
the shape was bound to them. To move bones to a better place in it, do that and bind again. Skeleton, in Modifiers, has whether joints stay full or get thinner.
Mirror gives the other half to the bones of the other side: `Arm.R` for `Arm.L`, or the one that lies there.

In scripts: `run bone.add name=Low from=0,0,0 to=0,0,2`, `run bone.grow name=High`, `run bone.bind name=Bar to=Low`, `run bone.rest`. `./run.sh boning` tests all
this, and `./run.sh blending` bends random shapes with random skeletons here and in beemodelrt and compares them.

How much each bone moves can be painted too: `./run.sh weights`, or Shift+P with a bound shape selected. The shape shows what one bone has, from blue, nothing, to red, all of
it. Drag gives the bone more, Ctrl takes away, and Shift softens. Alt and a click takes the bone that is there, and so does the list in Properties, Brush. "Both sides" gives the
bone of the other side the same. Work out again forgets what was painted. In scripts: `run weight.stroke name=Bar bone=High at=0,0,4 radius=0.8`, and `run weight.put bone=High
weight=0.5`, which in edit mode is for the selected vertices. The code is in `BeeModel/scene/src/pulling.blood`, `BeeModel/ops/src/weigh.blood` and `BeeModel/app/src/weigher.blood`.

## Physics

Things fall, slide, roll, pile up, hang on joints and break. `./run.sh falling` and `./run.sh breaking` open scenes to try it with: Space plays and stops, Left and Right go a
frame back and on, and with Shift to the first and last one. Select an object, and Physics in Properties says
whether it falls (Active) or is fallen on (Passive), what shape it is taken for, its mass, friction and bounce. The Object menu has it for all
that are selected, and "Begin here", which leaves them where they have fallen to. After a change it falls anew, up to the frame that is shown. Undo and saving know of it all.

"Break into pieces" cuts an object that falls into as many pieces as you say, held together until something hits it hard enough. "Breaks at" is
how hard; "Falls apart by itself" needs no hit. The pieces are folded under the object in the list. On smooth round things faint cracks may show
before they break.

"New joint" ties the selected object to the world, or two that are selected to each other: fixed, a point, a hinge, a slider, a spring or a rope.
The joint is an object of its own, which can be moved and turned, and its panel has what it holds, its ends, a motor and the force that breaks it.

`BeeModel/physics` has the engine, which knows nothing of scenes, and `BeeModel/scene/src/fall.blood` joins the two.
`./run.sh physics` plays twenty-two worlds here and in beemodelrt, and wants every place to be the same to the last bit after every frame.
It needs `rustc` and a checkout of beemodelrt beside this one.

Cloth hangs, falls and folds over what takes part, and a soft body gives way and comes back to its shape. Physics in Properties makes them of what is selected, says how
heavy, stiff and firm they are, and where they are held: at an edge, the corners, the rim or by another object. "Keep this shape" makes the shape at this
frame their own mesh. The menu Add has wind, a fan, a whirl, a magnet and a force that pushes away, whose strength can have keys; rain, snow, sparks, leaves and a
fountain; and a block of water, a tap and one with honey. Any object can spray particles or be liquid as well. `./run.sh cloth`, `soft`, `wind`, `rain`, `water` and
`float` open scenes to try them with, and `./run.sh bending` tests them.

Gravity is at the bottom of Physics in Properties. Object, Bake to keys gives what falls keys for how it does, in place of physics, so that they can be changed.

The window uses all processor cores for this, and the result doesn't depend on how many there are. Liquid takes the most: the first time a fine one plays slower
than it should, and after that from memory.

## Opening and saving

New, Open, Save and Save as are in the File menu, with Ctrl+N, O, S and Shift+S. The page for choosing a file searches as you
type, below the folder too, and takes a path such as `~/Models`; a star keeps a folder among the favourites. A save writes a new file and
then puts it in the place of the old one, which stays beside it with a 1 after its name (`x.bee1`). What this version doesn't show, such as
lights and animation, stays in the file. It asks before changes are lost, and doesn't write over a file that isn't a BeeModel
scene, that the old BeeModel made, or that another program has changed meanwhile.

What isn't saved is copied by itself: at the first change, and then every 30 seconds while there are more (up to a minute for a large scene). The copies are
in `~/.local/state/beemodel-blood/copies`, where only you can read them. Your own files and their `.bee1` are never written by that, which is
where this differs from beemodelrt: its autosave also writes to the file itself. After a crash, a kill or the end of the session the next start offers the copy; it comes back as a
scene without a file, so Save asks where to, with the old name filled in. File, Recover… asks again. A copy goes once its work is saved, or given up.

`BeeUi/shell` has all this for any app: `Files` with a `Document`. Disks are read and written on other threads (`src/disk.blood`), so
a slow one doesn't stop the window. The copies are in `src/copies.blood`: each window holds a lock, which the kernel lets go of however
it ends. Scripts leave none, unless `BEE_COPIES` names a folder. `./run.sh saving` tests it.

## Importing

File, Import… adds the objects of a Blender, Rhino, GLB, glTF, OBJ, STL, STEP or 3MF file to the scene, as one step to undo: with their names, faces, smooth and flat
faces, and the colours and pictures (PNG and JPEG) that the OBJ's .mtl file names, if they are beside it. The pictures become part of the scene, and of the file when it is saved. At the bottom
of the page one chooses which axis is up and a scale, as one unit is a metre here. What isn't taken over is listed.

STEP files (.step, .stp) have solids with exact curves and surfaces. They become meshes, in the size that the file says, with the
place, name and colours of each part; Round says how fine they become: 16, 32 or 64 parts in a circle. Parts that are there more
than once share a mesh. An assembly comes as a folder. `./run.sh FILE.obj` starts
with that file alone, and `run file.import path=x.stl scale=0.001` does it in a script, with `round=64` for STEP and Rhino files.

Blender files (.blend) of Blender 4.1 to 5.3 bring a whole scene: meshes, materials with their nodes and pictures, lights, cameras,
the sky and the settings of pictures, collections as folders, copies, modifiers, keys, and things that fall or are joined. What such a
file has from other files comes too, if those lie where it says. An older file has to be saved again with a newer Blender. In a scene that
has something already the sky, the film and the settings stay as they are. `./run.sh FILE.blend` opens one, and `./run.sh blender` a
sample: F12 makes a picture of it, as Blender does. Bones come with their weights and
movement, and bend here as they do there, normals that were set by hand stay, and a photograph all around gives its light.
Not yet: modifiers that aren't here.

Rhino files (.3dm) of Rhino 2 to 8 bring their objects in the size that the file says: solids, surfaces, extrusions, meshes, SubDs and
lights, with names, colours, materials and pictures, layers as folders, and what is hidden or locked. Blocks share their meshes. Solids are made
from their exact surfaces, as fine as Round says, also when Rhino saved no display meshes (SaveSmall); where that doesn't give a
closed one, the mesh that Rhino saved is taken. A SubD keeps its few points, with a Subdivision modifier. Lights are bright enough for what
they point at, as Rhino's have no watts. `./run.sh FILE.3dm` opens one, and `./run.sh rhino` a sample. Not yet: curves by themselves. Left out,
and listed: points, dimensions and text, hatches, pages for printing, history and what plug-ins put in. Files of Rhino 1 are refused.

GLB and glTF files (.glb, .gltf) bring a whole scene too: meshes, materials, pictures, lights, cameras, and what moves, with a key for each
frame. Data beside a .gltf comes along if it is in the same folder. `./run.sh toys` opens a sample from Blender. Bones come along with what they bend,
what hangs on them and how they move; Put bones in what is selected then gives somebody on two legs the standard ones. Several movements come one after another in time, and a message says which
frames each one has. Shapes of a mesh, as those of a face, come along with their names and how they move; [Faces](#faces) says what becomes of them. Not yet: normals set by hand, and packed meshes (Draco, meshopt).

3MF files (.3mf) bring their parts in the size that the file says, with names and colours. What was painted on faces in a slicer isn't taken over.

`BeeModel/exchange` reads OBJ, STL and 3MF, `BeeModel/gltf` GLB and glTF, `BeeModel/step` STEP, `BeeModel/rhino` Rhino and `BeeModel/blend` Blender files, on another thread, so the window goes on. `./run.sh importing`
tests it, and `./run.sh exchange` reads thousands of files, whole and damaged, here and in beemodelrt, and compares what was
found. `./run.sh blending` does so for Blender and glTF files, and compares the scenes that come of them too, and what is exported. Both need `rustc` and a checkout of beemodelrt beside this one. `./run.sh rhinos FOLDER` compares what is read in Rhino files with what
McNeel's own `rhino3dm` for Python finds in them, and reads thousands of damaged ones.

## Exporting

File, Export… writes all that is shown, or only what is selected, for other programs. Kind says which:

| Kind | For | What goes with it |
| --- | --- | --- |
| GLB | The web, games, Blender | Materials, pictures, groups, and what moves, frame by frame; or characters with bones, a movement for each ready action, and shapes of the face |
| OBJ | Nearly every program | Colours in a .mtl file beside it, and pictures beside that |
| STL | 3D printing | Only the shape; × 1000 makes millimetres of metres |
| STEP | CAD | Solids with flat faces, names and colours, in millimetres |
| 3MF | 3D printing in colours | One thing of several parts, with their names and colours, in millimetres |
| USDZ | iPhones, iPads and Macs, also in the room | Materials and pictures; nothing moves |
| Blender | Working on in Blender | The whole scene: materials with their nodes, lights, cameras, sky, folders, bones, keys, modifiers, and the shots of a film |
| Web page | Anybody with a browser, on a computer or a phone | The model and a viewer in one file, with the cartoon look and what moves |

For games, select a character and choose Each ready action for Movement. The GLB then has each action as an animation with its name, 26 for somebody on two legs. They go
round where that makes sense and stay in one place, so the game moves the character. Each animation has in its `extras` how fast it walks, as `speed` in metres a second. Seventeen bones
bend the body, by the names of BeeModel, of Unity's Humanoid or of Mixamo. The twelve values of a face are shapes (morph targets), such as
Smile and Blink Left, and some more for two of them together. `./run.sh game` makes such a file of Mika, `build/mika.glb`, and opens it again.
In a script: `run file.export path=mika.glb objects=Selected clips=all bones=Mixamo`, or `clips=Walk,Wave`.

For a printer, 3MF says what the size is and which part has which colour, so a slicer needs to ask nothing. Before, BeeModel looks at each part: whether it is
closed, and if not, where; whether a wall is thinner than 0.8 mm; and whether all of it fits the printer that you chose. As large as fits makes it so large.
`./run.sh print` has a small example in two colours. In a script: `run file.export path=x.3mf bed=256,256,256 fit=true`.

A web page is one `.html` file, so you can mail it or put it on a website. Whoever opens it can turn the model, tap a part for its name and its size, and play what moves.
It needs no network and no other program. A policy in the page lets only its own script run and keeps it from loading or sending anything, so nobody hears that it was opened.
In a film the page has the shot that you look at, with what its pictures show and nothing of the other shots, and it opens as its camera sees it. Seen first puts the picture
that F12 made before the model. May be saved adds a button that saves the model as a GLB. Without it there is no button, but the model is in the page all the same,
and somebody who knows how can take it out. It needs a browser with WebGL 2. Rooms behind windows are plain glass there, and trees and streets make pages of 10 to 30 MB, which may be too large for mail.
`./run.sh page` makes three. In a script: `run file.export path=mika.html clips=all picture=true save=true`. `./run.sh paging` tests it, and
the viewer is in `BeeModel/ops/page`: run `tools/gen_page.py` after a change there. Not yet: other shots in one page, cameras that move with the film, and the live scene on a phone beside you.

A Blender file (.blend) is written by the Blender that is on your computer, 4.2 or newer, so it fits that version. BeeModel finds it among your programs and where Flatpak,
Snap and Steam put it; otherwise start BeeModel with `BEE_BLENDER=/path/to/blender`. It works in the background, without a window and without your settings and add-ons, and that takes some seconds.
The shots of a film are markers on the timeline, each with its camera, so Space plays the film in Blender as here. Keys stay keys, and modifiers that Blender has too can still be changed there. What bones, actions,
physics and paths do is there frame by frame. Faces and shapes of a mesh are shape keys. The cartoon look is a group of nodes, for EEVEE, and ink is drawn by Freestyle, in pictures only.
Afterwards BeeModel lists what Blender hasn't the same, such as fur, fog, rain and cards with text. A file that comes back into BeeModel has the same things, places and materials; people are bones and meshes
then, until `film.cast name=Mika` makes a character of them again. `./run.sh toblender` hands the cartoon to Blender and opens it there. In a script: `run file.export path=film.blend`. `./run.sh blendout` tests it, and
what runs in Blender is `BeeModel/ops/blender/make.py`: run `tools/gen_make.py` after a change there.

The page of File, Export… shows how large it is going to be. Afterwards BeeModel says what such a file couldn't hold, and what isn't closed or is inside out.
A file is written as a whole or not at all, and those of other programs beside it stay as they are. In a script:
`run file.export path=x.stl objects=Selected scale=1000 up=Y replace=true`. `./run.sh exporting` tests it.

## AI

The AI menu opens the assistant: a panel in which you talk with Claude. It is the Claude Code of this computer with your own account, so that has to be
installed and signed in (`claude`, once, in a terminal). It gets BeeModel's tools and nothing else: no files, no shell and no web. What you write, and what it
sees of the scene, goes to Anthropic; nothing starts before you send something. New talk, at the top of the panel, begins another conversation; the one before is
kept until BeeModel is closed, and Earlier talks goes on with it.

The same menu lets other AI programs of yours into the window: to look, to edit, and to use files, until you turn it off or close it. "Copy the
command for Claude Code" gives the line that connects it. Any other program that knows MCP can start `build/beemodel --mcp`.

What an AI makes itself it can change at once. What it would change or delete of anything else is a proposal: the views show it, and below them you accept or
reject it. It asks each time before it has a film made. All that it does is one step to undo for each piece of work. It writes over no file that it didn't write itself, but for the one of the scene.

To prove that something works an AI asks what happened, in place of looking at pictures: `look` with "happened" plays it all and tells what hit what first, how fast, and where it comes to rest; the angles that a joint goes through, and whether it reaches its end; how far cloth stretches; and how much of a liquid is in or on what. It warns of what falls out of the scene, what is inside something else at the start, and what never rests. The same scene always gives the same report. `joint.room of=Door at=0.5,0.5,1 axis=0,0,1 low=0 high=90` turns something without changing it, and tells the smallest gap to each thing that it comes near, and at which angle; `slide=true` has it slide. `./run.sh chest` is a scene to try this with.

All mistakes of a call are told at once, each with what was probably meant, and then nothing is changed. The same commands can be done for a list of values ("each"), and a change can bring its picture along. `./run.sh tokens` counts what ten fixed jobs cost an AI, estimated by the letters and without one, and fails if a job has become larger.

The packages are `BeeUi/mcp` (the protocol), `BeeUi/link` (the socket, and the program in the background), `BeeModel/ops` (`agent.blood`, `tools.blood`: what an AI may do) and
`ai.blood` and `assistant.blood` in `BeeModel/app`. `./run.sh ai` tests them.

## .bee files

`BeeModel/files` reads and writes them as beemodelrt does; `src/form.blood` describes the format. beemodelrt proves that no
file makes its reader panic. Blood has no such proof, so tests with cut off and damaged files stand in for it, and
`./run.sh files` compares both versions on thousands of files. It needs `rustc` and a checkout of beemodelrt beside this one.

## Blood and C

Only `BeeUi/window` and `BeeModel/view` have C, which is beemodelrt's, unchanged. `extern service Shim`
declares its functions: a slice `[T]` becomes a pointer and a `size_t`, which is how that C takes its arrays already.
Blood compiles the C itself, from the list in `package.blood`. A package that depends on it says `allow_ffi: true`.
Three things to know:

- `#embed` needs clang 19 or newer, so `run.sh` sets `BLOOD_CC`.
- Blood refuses C flags that it doesn't know, `-fstack-protector-strong` among them; beemodelrt builds with it.
- `tools/gen_window.sh` and `tools/gen_view.sh` make the Wayland protocols and shaders before Blood builds, as Blood runs no other tools.
