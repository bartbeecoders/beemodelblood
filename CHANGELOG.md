# Changelog

What each version of BeeModel in Blood brought. The number is in `BeeModel/app/src/version.blood`; the website shows this file.

## [0.69.0] - 2027-01-02

Any area can be torn off into a window of its own, as for a second monitor.

- The new first button at the right above an area puts it in a window of its own, and so does Own window in its menu. Or drag what is free of the bar above it out of the window and let go. Move the new window to your other monitor as any window.
- View, In its own window opens any editor that way, also one that the main window doesn't show: the Timeline over the whole second monitor, for instance, or a view through the camera.
- All windows show the same scene at once. A click, a key or a drag works in each, on monitors with another scale too, and keys go to the window in front. Up to eight can be open, and the areas in them split like those in the main window.
- Close such a window, or press the button above its area, and the area goes back to where it was. All back to the main window, in the same menu, does that for all. Another page leaves the windows open.
- The windows, their sizes and what is in them are there the next time.
- New commands: `app.tear` and `app.untear`. `app.areas` lists the windows too.
- Not yet: dragging from one window into another, as from the Library into a view. Where a window opens is up to the desktop, also the next time. While the main window shows a picture from F12 or the file browser, the others wait.

## [0.68.0] - 2027-01-02

Films by the graphics card are made sooner, with the same pictures.

- The card begins the next frame while the processor still develops the last one, writes it, and prepares the one after. Until now each waited for the other.
- With fur less is copied for each frame, and the strands are packed for the card in less time.
- A picture is fetched from the card as soon as it is there, instead of a few frames later.
- `BEE_TIMES=1` writes when each step of a film began, and `tools/film_times.py` says how long each takes.
- `tools/test_film_card.sh` tries films by the card.

## [0.67.0] - 2027-01-02

The Library has materials, and free models and materials from the net. `./run.sh library` opens six teapots with the library beside them.

- Materials is a new page of the Library: 32 ready ones, as gold, glass, wood, marble, rust and wax, each with a picture. Select something, click one, and Make it of that. Keep in the library, in the Material tab of Properties, puts a material of your own there, with its picture and its nodes.
- Online, beside it, looks for models and materials at Poly Haven and ambientCG, where all is free for everything (CC0), and among the sample models of Khronos, which each have a licence of their own. What you get is in your library from then on, also without the net, and who made it is in the credits of a film that has it.
- Nothing is asked of the net before you open that page, or the assistant looks there for you. It goes through the program `curl`, and only to those libraries, which see BeeModel's name and version and what you look for.
- Everything of your own in the library has a name and a few words that say what it is. Both can be changed there, and it is found by them.
- The assistant finds things in the library and on the net, gets them, and keeps what it makes. It can't change or take out what you put there.
- A prop can also be a light, a camera or anything else without a shape, alone or in a group.
- A prop or a character with a picture on it came out of the library without that picture, once the film was saved and opened again. It keeps it now.
- New commands: `material.use`, `material.save`, `material.forget`, `library.list`, `library.describe`, `library.online`, `library.get` and `library.stop`. Other AI programs have a new tool, `library`.
- Not yet: what makes a surface uneven (normal maps and bumps) and where it is rough or of metal, from the net's materials: they have their picture, and how rough they are on the whole. Skies and Sketchfab, which needs an account, aren't there either.

## [0.66.0] - 2027-01-02

An Outliner that is easier to work with: folders, names, any order, and a picture of what the pointer rests on. `./run.sh film` has a list with folders to try it in.

- Rest the pointer on an object, a group or a folder: a card beside the list shows a picture of it, with its faces, size and materials. Of a camera it shows what that sees. The list's menu turns it off.
- Drag something between two rows and it goes there, so the list has any order that you like, folders too. In the middle of a row it goes on the object or into the folder, as before. A shut folder opens while you hold something over it, and near its ends the list scrolls.
- F2 renames what is selected, right in the list, and Tab goes on to the next name. With several selected it asks for one name that each gets with a number, or for a part of their names to replace.
- New folder has a picture of its own below the list. The right button on the empty part of the list has New folder, Sort by name, Tidy, Open all and Shut all; that of a folder has Rename, Sort by name and Delete with all in it.
- The order is in the `.bee` file. Older versions open such a file too, but without that order.
- New commands: `object.rename`, `folder.order` and `folder.sort`, and `folder.remove contents=true`.
- Not yet: a list of pictures instead of names, and dragging from the Outliner to another program.

## [0.65.0] - 2027-01-02

Scenes with trees, buildings and several sets open sooner, and look just the same.

- On the processor that it was measured on, the samples `trees`, `sets` and `buildings` open 30 to 38% sooner, `fog` and `weather` about 20%. A saved file with trees opens in 0.35 s instead of 0.6 s. Scenes with fur, a meadow or only characters open hardly sooner.
- The skin of trees and characters is worked out for eight places at once.
- Where a camera can stand, and whether something is before a face, is looked up only in the part of the scene that matters for it. So checking the shots of a film takes about half as long.
- `./run.sh speed` has a new column, "film frame": how long the graphics card takes for a frame of a film. It also says how much of an NVIDIA card's memory is free, and what BeeModel said where something couldn't be measured.

## [0.64.0] - 2027-01-02

A magnet: what you move snaps to other things. `./run.sh magnet` has a cup for a table, a lantern for a roof and a wall for another wall.

- The magnet is in the head of the 3D view, and Shift+Tab turns it on and off, also while you move something. Ctrl leaves it free for a moment; without the magnet, Ctrl snaps.
- Beside it you choose to what: whole steps, points, edges, middles of edges, faces, or anything that is near. A mark shows where it holds on, and the line below says to what.
- On a face a thing stands or leans without a gap. With X, Y or Z it goes only that way, until it touches: so a wall ends where another one begins. "Lie flat on faces" turns it too, as a lamp on a sloping roof.
- It works for the points of a mesh in edit mode and for those of a path as well.
- Object, Put on the active one: what is selected goes on top of the one that you clicked last, under it or against a side, until they touch. The AI assistant has it too: `object.put name=Cup on=Table`, `side=Right`, `flat=true`, `gap=0.01`.
- New commands: `transform.magnet` and `object.put`.
- Not yet: turning something so that it snaps, and snapping to the middle of a face.

## [0.63.0] - 2027-01-02

Wind that is seen in grass and fur, woods with rivers and roads, and weather that leaves traces. `./run.sh meadow`, `./run.sh valley` and `./run.sh storm` show them.

- Wind bends grass, flowers, fur and hair, as it does flags and trees: long and soft ones far, short and stiff ones little, and waves go over a meadow. It is on wherever there is a wind, in the 3D view, drafts and final pictures. Sway says how much, and 0 stops it. The copies of a meadow still share one mesh.
- A landscape gets a wood of several kinds of trees: more in valleys, none on steep rock, in water or on roads. Far trees are shown in a simpler shape, so the view turns smoothly.
- A river begins where you click, finds its way down, cuts its bed and ends in the lake. A road goes where you click: the ground under it is made even, and over a river it gets a bridge. What you shaped by hand stays. Both are paths, so cars and people go along them, and when you move their points the land follows.
- A storm has lightning: a flash that lights the whole scene, a bolt, and thunder that comes later the farther it is, also muffled in a room. It comes by itself by a seed, the same each time, or at a frame that you choose. Flashes never follow each other faster than is safe to watch. Storms of older files stay without it until you turn Lightning up.
- Drops run down windows in the rain, also seen from inside a room.
- Feet leave prints in lying snow, worked out from what somebody does, and falling snow fills them again. Clothes and hair get darker in the rain and white in the snow by and by.
- Cartoons get a drawn bolt, drawn drops and simple prints.
- A place lower than all that is around it is no longer dry in the rain by mistake.
- Scripts and AIs have `terrain.forest`, `terrain.river`, `terrain.road`, `render.lightning`, and `sway=` with `fur.set` and `object.scatter`.
- Not yet: prints of tyres and of things that fall.

## [0.62.0] - 2027-01-02

A scene or a whole film as a Blender file. `./run.sh toblender` hands the cartoon to your Blender and opens it there; Space plays it.

- File, Export… has the kind Blender. The Blender that is on your computer, 4.2 or newer, writes the file, so it fits that version. Without one BeeModel says what to do; `BEE_BLENDER=/path/to/blender` names one that it doesn't find by itself.
- Meshes, materials with their nodes and pictures, lights, cameras, the sky with its times of day, folders, bones and keys go along, and so do the modifiers that Blender has too, which can still be changed there. What bones, actions, physics and paths do is there frame by frame, and faces are shape keys.
- The shots of a film are markers on the timeline, each with its camera, and the sound of the film is in it.
- The cartoon look is a group of nodes for EEVEE, and ink is drawn by Freestyle, in pictures only.
- What Blender hasn't the same is listed afterwards: fur, fog, rain, liquids that move, the rooms behind windows, cards with text and a few more.
- Such a file comes back into BeeModel with the same things, places and materials. Somebody in it is bones and meshes then, until `film.cast name=Mika` makes a character of them again.
- Scripts have `file.export path=film.blend`, and an AI that may use files can write one too.
- Not yet: face shapes that come back in from Blender files, and strands of hair and fur.

## [0.61.0] - 2027-01-02

Shorter ways to a command, and back.

- The menus are shorter: Add, Object, Mesh and View have sub menus for what belongs together, as buildings, trees, lights or physics.
- The right button in the 3D view opens a round menu with eight things around the pointer: for objects, for the mesh in edit mode, or for an empty place. Click one, or hold the button and pull towards it. More… has the whole list, and Edit, Settings, Look brings that list back for good.
- F3 finds any command by what you type: "bev" and Enter bevels what is selected. Other words for it work too, as "copy" for Duplicate. What it still needs is asked for in the same field, and what you found lately comes first.
- The numbers of what you did last are in a small panel at the bottom left of the view. A change does it again with that, and it stays one step to undo. F9 types in the first number. It works for the last step of the AI assistant too.
- Edit, Undo history… (Ctrl+Alt+Z) lists all steps. A click goes back to one, or forward again. What the assistant did for one request is together there, and one click takes all of it back. New commands: `edit.history`, `edit.change`, and `steps` for `edit.undo` and `edit.redo`.
- New talk, which begins another conversation with the AI assistant, is always at the top of its panel. Before, it was only there when the panel was wide. Earlier talks are kept until BeeModel is closed, and you can go on with them.


## [0.60.0] - 2027-01-02

Doors that open, and rooms that light the street. `./run.sh door` shows both: Mika leaves a house at night, by ready actions alone. Space plays it.

- The door of every building turns on its hinge: Door, in Properties, Modifiers, from 0 to 1, with keys if you like. Wide doors of glass have two leaves. Behind it is a hall with a lamp, whose light falls on the steps when the door is open.
- Two new actions, Open and Close: the hand goes to the handle and along with it as far as the arm reaches, and the door gets its keys by itself. Walk to a building now ends at its door, outside or in the hall, where the handle is in reach.
- Rooms with the light on light what is before their windows, in Final pictures, in drafts and with the cartoon look. Those walls count that matter most in the picture, 24 at most. The night street of `./run.sh buildings` takes about 15% longer for it in a final picture and 10% in a draft, on the processor.
- The steps before a door are three, so that small characters get up. Buildings in older files get a hall too.
- `building.set name=House door=1`, `key.insert name=House what=Door value=1`, `action.add who=Mika act=Open to=House`; `building.list` tells where somebody stands to open each door.

## [0.59.0] - 2027-01-02

Poses that go from one character to another, and the faces of characters from GLB files. `./run.sh poses` opens both.

- Copy pose takes how a character stands, and Paste pose puts it on another one, large or small, with the feet on the ground and keys at the frame that is shown. Paste mirrored exchanges left and right. Select some bones for those alone.
- The library has a shelf of poses with pictures: 14 ready ones, as Hero, Thinking or Kneeling, and room for your own. Stride and Passing with their mirror images are a walk.
- A pose can be held as an action, Pose, and blends with the actions beside it.
- GLB and VRM files bring the face shapes of their characters along, with what moves them. Each has a slider with keys in Properties, Object, Shapes. Names of ARKit, VRM, VRoid, MMD and BeeModel itself are known, so moods, blinking and Say work at once; for other names you choose what each shape means.
- A character that goes out as GLB and comes back makes the same faces. Most moods are within a few millimetres of before; the eyelids of a laugh are about a centimetre off on Mika, as such a file can only add shapes up.
- Commands: `pose.copy`, `pose.paste`, `pose.save`, `pose.forget`, `pose.list`, `shape.set`, `shape.list`, and `action.add act=Pose pose=Hero`.

## [0.58.0] - 2027-01-02

Words that stand in the scene as solid letters: a title whose letters fall and bounce, the name on a shop, a number on a door. `./run.sh letters` shows them.

- Add, Text puts a word in the scene. It stays a text: Properties, Object, Text changes its words, its font, how high and how thick its letters are, how far their edges are rounded, and the space between letters and between lines.
- The font is one of BeeModel's own, any other one on your computer, or a TrueType or OpenType file. It is kept in the file, so that the words can be changed elsewhere too, unless the maker of the font forbids that. A letter that the font lacks comes from another one.
- Materials, the look of a cartoon and modifiers work on letters as on any other shape. Modifiers go on when the words change. Every letter is a closed shape, with its holes and accents, also for a 3D printer.
- Letters apart makes an object of each letter, for physics and for keys. Let them fall also has them fall one after the other when it plays.
- The words can be others in each language of the film. They are among what there is to translate, and change with the language that is shown.
- Scripts and AIs have `object.add kind=Text words="The End" thick=0.1`, `letters.set`, `letters.apart`, `letters.fonts` and `file.font`.
- Not yet: right-to-left writing and letters that change their form beside others, as in Arabic and Hindi, and the in-between weights of fonts that have those.

## [0.57.0] - 2027-01-02

Drafts by the graphics card.

- A draft is made by the graphics card, where there is one that is fast at following rays: sooner than the processor draws it, and it looks nearly like Final, with light that goes from one thing to the next, soft shadows and real mirrors. That holds for F12 and for films.
- Without such a card, or with Made by at The processor (`device=CPU`), the processor draws drafts as before. All frames of a film are made one way, also when other computers help, and its shots are made again when the way changes.

## [0.56.0] - 2027-01-02

The graphics card is ready sooner, with the same pictures.

- What the graphics card's driver makes of BeeModel's shaders is kept, in `~/.cache/beemodel-blood`, and isn't made again at every start. Until now the first picture of a script, and a window that opens, could wait for all of it. A new driver makes it anew, and the folder can be deleted at any time.
- The first time it is made on several cores at once, and only for the kind of tracer that the card uses, in place of both.
- `./run.sh speed` tells how long the card needs to get ready, the first time and from then on, and how long the picture after the first one takes.

## [0.55.0] - 2027-01-02

- The settings are in a dialog of their own, with tabs: Edit, Settings. Look has the theme, the accent and the size; Sound the volume, the program that speaks and the permission for music; Pictures who makes them; Assistant what it may do, its model and what it hears. They were in Properties, View before, or spread over the window. `run app.settings page=Sound` opens a page.
- At the bottom of the window, on the right, are the frame rate and the version. The window only draws while something moves or changes, so the frame rate is a dash while all stands still.

## [0.54.0] - 2027-01-01

Faster, with the same pictures to the last dot. `./run.sh speed` measures it on your own computer.

- Scenes open sooner: `sets` and `trees` in less than half the time, `fog`, `buildings` and `weather` in about 60%, `cartoon` and `fur` in about 80%.
- A film that the processor makes, and every draft film, keeps what didn't change from one frame to the next, in place of making all of it ready again. That counts most for small pictures.
- Final pictures by the processor lose their grain in about 60% of the time.
- Drafts use many cores better, and large models and fur are ready for rays sooner.
- `./run.sh speed` tells how long each sample takes to open, to show in the 3D view, as a draft, and as a final picture by the graphics card and by the processor. `BEEMODEL=path ./run.sh speed` does it with another version.

## [0.53.0] - 2027-01-01

Pictures that look more real. `./run.sh photo` shows an ear with a lamp behind it, new and worn crates, and a neon sign at night: F12 makes a picture.

- Light goes into skin, wax, marble, milk, jade and leaves, and comes out in another place. Properties, Material, Finish has them ready, and Light goes in, How far and its colour for your own. It looks as in Blender's Cycles, and .blend files bring it along (Subsurface).
- The skin of the characters in the library has it. Drawn with the cartoon look they are as before.
- Things can be worn: Round edges catch the light without a change to the mesh, Smudges make the shine uneven, Dirt lies in the corners, and Differs by copy makes each copy a little lighter or darker. "Used" sets them all.
- The node Wear gives the same to a net of nodes: how near an edge is, what lies in corners, and a number for each copy. The ready net "Worn paint" is made with it.
- Properties, Render, Photo look: glow around what is bright, dark corners, colour fringes, film grain and age, or ready ones: Photograph, Old film and Dream. It is put on finished pictures, so a film gets another look without a shot being made again. A shot can have its own.
- Focus on, of a camera, keeps it sharp at the eyes of somebody, wherever they go.
- Clear background: the picture has only what is there, with its shadow if you like, to lay on a page or over another film. In Draft and Final, as .png, and films as .webm, .mov or numbered .png. Glass is half clear, and blurred things fade out.
- In pictures shows only somebody, or one thing. Put in a studio gives it a plain ground, soft lights and a camera at once, and Leave the studio takes them away.
- `material.finish`, `render.look`, `render.studio`, `render.set clear=true only=Mika` and `camera.set on=Mika` for scripts and the assistant.
- Not yet: copies inside one Array that differ, edges and corners of the node Wear in the 3D view and in drafts, a glow that comes through a clear background, and kept shots for films with a clear background.

## [0.52.0] - 2027-01-01

Your model as a web page, to send to anybody. `./run.sh page` makes three and opens one in your browser.

- File, Export… has the kind Web page: one file with the model and a small viewer. Whoever opens it turns the model with a finger or the mouse, without BeeModel and without a network.
- What moves plays there, and a character with all its ready actions has a list to choose from.
- The cartoon look goes with it, with its steps and its ink.
- A tap on a part says its name and its size.
- Seen first shows the picture that F12 made before the model, and May be saved adds a button that saves the model as a GLB.
- In a film the page has the shot that you look at, with its light and its sky, and opens as its camera sees it.
- The page can't load or send anything: a policy in it allows only its own script.
- `file.export path=mika.html clips=all picture=true save=true` for scripts and the assistant.
- Not yet: other shots in one page, cameras that move with the film, and the live scene on a phone beside you.

## [0.51.0] - 2027-01-01

The assistant knows what happens, and needs less to find out. `./run.sh chest` is a scene to ask it about: does the lid open all the way, and does the door go past the bookcase?

- It can ask what happened when everything falls, turns and pours, and gets it in words: what hits what first and how fast, where it comes to rest, how far a hinge turns and whether it reaches its end, how far cloth stretches, and how much of a liquid is in or on what.
- It is warned of what falls out of the scene, what is inside something else at the start, and what never comes to rest.
- `joint.room of=Door at=0.5,0.5,1 axis=0,0,1 low=0 high=90` tells the smallest gap to everything near while something turns or slides, and changes nothing.
- All mistakes of a call are told at once, with what was probably meant. Before, it heard only of the first, and had to try again for each.
- The same commands can be done for a list of values, as chairs in six sizes, and a change brings its picture along if asked.
- A ready set is told of as one, and no longer with everything about every cup in it.
- For ten fixed jobs it reads and writes a quarter less, and calls less than half as often (estimated by the letters, without an AI): `./run.sh tokens` counts it, and fails if a job has become larger.
- Mended: what had fallen was told of at the place where it began, when the assistant looked at a later frame.

## [0.50.0] - 2027-01-01

More ways to model: bend whole things, let shapes flow into each other, make gears, bolts and nuts, and cover a hill with grass and flowers.

Bend whole things, as a house that dances with its door and windows. `./run.sh bend` shows it.

- Object, Bend all of it, bends, twists or leans a thing with all that hangs on it, makes one end smaller, or makes it uneven. Properties, Modifiers, Deform has the values, and keys can change them over time.
- Object, Put a cage around it, puts a net of points around one thing or several. Drag the points, and what is in it goes along.
- A simple box bends smoothly too: it gets the points that it needs, only as it is shown. Its materials, pictures, bones and fur stay as they are.
- `object.deform`, `object.cage`, `cage.move` and `cage.set` for scripts and the assistant.

Shapes flow into each other, so a figure made of balls gets one smooth skin. `./run.sh flow` shows one, and it walks.

- Select the parts, the body last, and Object, Flow together. You can still move each part, and the skin follows while you drag. Properties, Modifiers has how round it is where they meet, and how large its squares are.
- Each part keeps its colour, and the skin is closed, of even squares, so it bends well. Put bones in makes it walk.
- `object.flow name=Bob round=0.06`, and `done=true` for a mesh of its own, for scripts and the assistant.
- Not yet: colours that blend into each other where two parts meet.

Gears that turn each other, and bolts with nuts that fit. `./run.sh gears` shows them.

- Add, Machine part… makes a gear, a bolt, a nut, a rod or a tap. Their teeth and sizes are in Properties, Modifiers, in millimetres.
- A second gear comes beside the selected one with its teeth in the gaps, and in physics one that has a motor turns all the others, of 6 teeth or of 400.
- A nut has as much room around the thread of its bolt as you ask for, so both can be 3D printed. Holes of gears are true cylinders in STEP files.
- `object.gear` and `object.thread` for scripts and the assistant.

Grass, flowers, stones and trees all over a hill. `./run.sh meadow` shows one with 10,000 tufts of grass.

- Object, Scatter on it… puts them on the active object, from the library or what else is selected. Each is turned and sized a little differently. Properties, Modifiers changes how many, how large and where.
- Nothing grows through a bench or a house, nor where somebody walks.
- All copies share one mesh, in the view, in pictures, in the file and in GLB and USDZ files, so thousands cost little. Apply makes an object of each.
- `object.scatter on=Meadow like="Tall grass" count=10000` for scripts and the assistant.

## [0.49.0] - 2027-01-01

Files for games, for 3D printers and for phones. `./run.sh game` writes Mika for Godot and Blender, and `./run.sh print` a coaster in two colours for your slicer.

- A GLB of a character has its bones now, all ready actions as movements with a name of their own, such as Walk, Wave and Laugh, and the looks of its face as shapes: twelve of them, for the mouth, the eyes and the mood. What walks stays in one place, as games want it. Movement, in File, Export…, chooses between that and only what the film shows.
- Bones can have the names of BeeModel, of Unity's Humanoid or of Mixamo, so that the movements you have there fit.
- Such a GLB comes back as it went out: bones, skin, clothes and every movement, one after another in time. Its message says which frames each one has.
- 3MF is new, for PrusaSlicer, OrcaSlicer and Bambu Studio: one thing of several parts, each with its name and its colour, in millimetres, standing on the bed. It can be imported too.
- Before it is printed BeeModel says which part isn't closed and where, what is thinner than 0.8 mm, and whether it is larger than the printer. Printer, in File, Export…, knows common sizes, and As large as fits makes it so.
- USDZ is new, for iPhones and Macs, which show such a file in the room as well: with materials and pictures, standing still.
- `file.export path=mika.glb clips=all bones=Mixamo`, `clips=Walk,Wave`, `file.export path=x.3mf bed=256,256,256 fit=true` and `path=x.usdz` for scripts and the assistant.
- Not yet: shapes of a face that a GLB file brings, and movement in USDZ.

## [0.48.0] - 2027-01-01

Buildings for the streets of your films, each one different, with rooms behind every window. `./run.sh buildings` shows a street of ten by day, at night, past its windows and as a cartoon.

- Five styles: a brick building, a canal house with its gable to the street, a stucco house with shutters and balconies, a block of flats and an office tower. Floors, width and depth are in your hands, and a seed makes each another one. The floor at the street can be a shop.
- Behind the glass are rooms with furniture, lamps, curtains and now and then somebody in them. They move as real rooms do when the camera goes by, but they have no shape, so a street of them stays light.
- At night the lights are on in some of them, and Lit rooms says in how many. By day those lights hardly show.
- Dirt has rain run down the walls and darkens them at the street, so that they don't look new.
- With the cartoon look the rooms have flat colours too.
- Add, Building… puts one in the film, and the Library has all five, with Another one like it. Properties, Modifiers changes everything later.
- For your own models there are two more materials ready in the node editor: Rooms and Old wall. The node Rooms says how large the rooms are, how many are lit, and whether they are homes, offices or shops. The node Surface has an input Glow, so that a material can shine in places.
- `building.add style=Brick floors=5 width=12 seed=2`, `building.set`, `building.again` and `building.list` for scripts and the assistant.
- Not yet: rooms that light the street outside, and doors that open.

## [0.47.0] - 2027-01-01

Landscapes: hills, mountains, dunes, an island in the sea, and a far row of hills for behind a street. `./run.sh land` shows five of them, with somebody in each.

- Add, Landscape… makes one in a second, around the set of the film if there is one. In its middle it is flat, for what happens there, and the same seed always gives the same landscape.
- Properties, Object, Landscape has its values: the sort, the colours of summer, autumn, winter or a desert, how high it is, how far from hill to hill, how rough, how large the flat middle is, and a lake behind it. Another one takes the next seed.
- Grass, rock, sand and snow come by themselves, by how high and how steep it is. They are ordinary nodes, so you can change them.
- It is a mesh like any other: characters walk over it, things fall on it, and you can sculpt it. What you shaped by hand stays so until you click Make it anew.
- `terrain.add kind=Hills size=200,200 height=30 seed=4`, `terrain.set lake=12`, `terrain.put name=Tree` to stand something on it, and `terrain.height at=12,-4` for scripts and the assistant.
- Feet of people and animals stand better on steep ground: they went up to 2 cm into it.
- Not yet: many trees or dense grass at once over a whole landscape, rivers, and roads that follow it.

## [0.46.0] - 2027-01-01

Fur, hair and grass: a furry cat, a plush bear, a carpet or a lawn by one setting on an object. `./run.sh fur` shows a dog, a cat and a girl with hair on a lawn, and a plush bear on a carpet.

- Add modifier, Fur, in Properties, Modifiers. Ready look has Fur, Plush, Grass, Carpet and Hair, fitted to the object; length, density, stiffness, clumps, curl and the colour of the tips can be set.
- Fur goes along when a character moves, and has the same strands in each frame, so nothing flickers. It is in the 3D view, in drafts, in final pictures by the processor and by the graphics card, and in cartoons, where the ink goes around the whole animal.
- A file keeps only the values, not the strands.
- A final picture with fur took about three times as long as the same one without, in two tries; the README has the times.
- `fur.add who=Bruno look=Fur`, `fur.add name=Lawn look=Grass top=true`, `fur.set` and `fur.remove` for scripts and the assistant.
- Not yet: wind that moves fur, strands in files for other programs, and painting where it grows.

## [0.45.0] - 2027-01-01

Pages for each kind of work, as tabs at the top of the window, as in Blender and the earlier BeeModel.

- Beside the menus: Modeling, Sculpting, CAD, UV, Painting, Shading, Animation, Film, Rendering and AI. Each divides the window in its own way and shows its own tab in Properties. Sculpting and Painting put the brush in your hand, and other pages put it away.
- The view goes along from page to page. What you change on a page stays there, also for the next time.
- Ctrl+PageUp and Ctrl+PageDown go from one to the next. + adds a page, like the one you have or as one of the ten comes; those of your own keep their own view. The right button on a tab renames the page, puts it back as it came, or removes it.
- The name of the file and what can be done now are in a line at the bottom of the window.
- Samples begin on the page for them: `./run.sh film` on Film, `./run.sh paint` on Painting.
- `app.page name=Film`, `app.page_step`, `app.page_add kind=CAD name="My parts"`, `app.page_rename` and `app.page_remove` for scripts of the window.

## [0.44.0] - 2027-01-01

Trees, bushes and ivy that grow from a few numbers, each one different. `./run.sh trees` shows every kind in the wind, ivy on a wall, and a wood of a hundred trees.

- Seven trees and a palm: oak, birch, willow, cherry, apple, poplar and spruce; two bushes, hazel and rose; a fern for in a wood or a pot; and ivy, which grows on whatever you put it on: a wall, a house, another tree.
- Each has two looks: round and simple for a cartoon, or with single leaves. Height is in metres, and a seed makes each another one. Leaves says how many it has, down to none as in winter, and its colour can be that of autumn.
- Add, Tree or bush… grows one. In the Library each has a picture of the very one that you get, its look, and Another one like it. Afterwards Properties, Modifiers changes all of it, with the same button.
- They sway in the wind of the scene, slowly, each at its own pace. Any frame looks the same however you come to it, so films stay whole when a part of them is rendered again.
- The forest and the street of the library have such trees now, no two alike. Sets that are in your films already stay as they are.
- A hundred trees play smoothly, as the 3D view no longer measures every shape again in every frame. That helps all large scenes: with a hundred leafy trees the processor's part of a frame went from 454 ms to less than 1 ms.
- New among the props: Flower pot, for a fern, a rose or a small palm. What is put on it goes along with it.
- `tree.add kind=Oak height=6 seed=3`, `tree.set`, `tree.again` and `tree.list` for scripts and the assistant.
- Not yet: leaves that let light through.

## [0.43.0] - 2027-01-01

Rain, snow and storms for whole films. `./run.sh weather` shows a street in the rain, in the snow and in a storm at night, and a kitchen that stays dry.

- Add, Weather, or Weather over the scene in Properties, Render: Rain, Snow or Storm, and how much falls. It falls around whoever looks, from any camera and in the view, so you never say where or how large it is.
- Roofs, awnings and trees keep it out. Nothing falls into a room, which is a folder with two walls or more, as the ready kitchen and living room are, though they have no ceiling.
- What faces up gets wet: darker and smoother, with puddles that mirror the houses. Or snow lies there, on roofs, trees and the road. It shows in the 3D view, in drafts and in final pictures, on the processor and on the graphics card.
- A cartoon gets fewer and larger drops and flakes, and puddles of one flat colour.
- Rain and storm are heard in the film, by themselves, and muffled in a room. Loudness of it says how loud.
- It brings clouds and a little haze, and its wind also moves flags, hair and cloth. Amount and Lying can have keys, so rain can begin and snow can pile up. Weather, in Properties, Film, Shot, gives a shot its own, or none.
- `render.weather kind=Snow amount=1 lying=0.8 wind=3`, `render.weather off=true` and `shot.set weather=Storm` for scripts and the assistant.
- Not yet: wet or white clothes that stay so, footprints in snow, rain that runs down windows, and lightning.

## [0.40.0] - 2027-01-01

Characters from a drawing: a picture of somebody becomes a 3D character with bones, who walks, waves, jumps and talks by the ready actions. `./run.sh robin` shows a boy beside the drawing that he is from.

- In the Library, From a drawing… asks for a PNG or JPEG of one whole figure, a name, a height and what to do about the face: as it is drawn, with a mouth that moves, or a new one. After some minutes they are in the library and in the film.
- Two free programs do the work on your own graphics card, one after the other: TRELLIS.2 of Microsoft makes the body, and SkinTokens finds the bones. Their makers say that 16 GB are enough for the body. `./run.sh get-drawing` fetches 17.7 GB once and builds both, and `./run.sh get-drawing small` 11.2 GB. Nothing of a drawing leaves your computer, and films with such characters may earn money.
- GLB and glTF files bring their bones now, with what hangs on them and how they move.
- Put bones in what is selected gives somebody from elsewhere, who has bones of other names and numbers, the standard ones in their places, so that all ready actions fit. The skin keeps how it follows, and fingers go with the hand. `character.bones` does so for scripts and the assistant.
- `character.draw path=robin.png name=Robin face=Mouth` and `character.draw_stop` for scripts of the window.
- The credits for YouTube name what made the body, and that it was an AI.
- Not yet: shapes of a face that a GLB file brings. Faces come from Give a face.

## [0.39.0] - 2027-01-01

Fog, halos and beams of light. `./run.sh fog` shows mist that rises in a street, a lamp at night, and an attic where the sun comes in through a window.

- Add, Fog, or Fog over the scene in Properties, Render. It gets thicker with distance, lies on the ground as high as you say, and has a colour. It shows in the 3D view, in drafts and in final pictures, on a cartoon as well.
- In final pictures lamps have a halo in it, and the sun comes through a window in beams, on the processor and on the graphics card. A draft has both, more roughly. Beams says how much they shine: 1 is as in the world.
- Amount, Height and Beams can have keys, so mist can rise. Fog, in Properties, Film, Shot, gives a shot its own, or none.
- A picture with fog took a quarter to two thirds longer in three tries, and had less grain than the same one without.
- `render.fog amount=0.02 height=3`, `render.fog off=true`, `shot.set fog=0.05` and `key.insert what=Amount` for scripts and the assistant.

## [0.38.0] - 2027-01-01

Animals on four legs, and birds that fly. `./run.sh animals` opens a little film in which a dog walks up to a child and sits down, a horse goes by, and a bird flies from a branch to a hand.

- Three new characters in the library: Bruno, a dog; Juno, a horse; and Kiki, a small bird.
- On four legs they walk, run, sneak, turn, jump, sit and look about. Each foot has its own time, and stays where it is put, on steps and hills too.
- Birds have three actions of their own. Fly and Glide go somewhere through the air and come down there; one after the other they go on without landing. Land comes down on a branch, a shoulder or a hand, and stays on it while it moves.
- The menus of actions show only what a body can do, and a command for anything else says what there is. `character.list` tells the assistant which actions fit whom.
- "Put bones in what is selected" sees whether your own figure stands on two legs, on four, or is a bird with its wings stretched out. `character.bones` takes `body` if it guesses wrong.

## [0.37.0] - 2027-01-01

Sky and sun by the time of day: one value makes it morning, noon, evening, sunset or night. `./run.sh sky` shows a day in a street, and `./run.sh cartoonsky` the same as a cartoon.

- Add, Sky, or By the time of day under Light all around in Properties, Render. Its time sets the sky, the sun or the moon, and the light that goes with them, in the 3D view, in drafts and in final pictures.
- Haze makes the day dull and the sky pale, Clouds cover as much of it as you like, and go by as the time does. At night there are stars and a moon.
- A cartoon gets a sky of a few flat colours, with round clouds, a sickle moon and drawn stars. Look of it has the real one or the drawn one always.
- Street lamps go on before the sun is down, and daylight in rooms goes with the day. Shines, among the values of a light, says it for each: always, by day or at night.
- Time, Haze and Clouds can have keys, so a day can go by in a shot.
- Hour, in Properties, Film, Shot, gives a shot a time of its own, so that a story goes from day to night with one set.
- `render.sky time=18:30 haze=2 clouds=0.3` or `time=Night`, `shot.set time=Sunset` and `light.set shines=At_night` for scripts and the assistant. A story that says it is night gets a night.

## [0.36.0] - 2027-01-01

Tails, ears, hair and scarves swing along with what somebody does. `./run.sh swing` opens a scene with a cat, a rabbit, a robot and a woman with long hair.

- Miso's tail, scarf and ears, Fern's long ears, Nora's hair, Pip's scarf and the lamp on Nib's head follow a little later when they walk, run, jump or turn, and come to rest after it. Nobody sets a key for it.
- Wind moves them too: a scarf flies, a tail bends.
- A frame always looks the same, whether the film plays or only that frame is rendered. So films that are made in parts, or by several computers, fit together.
- Properties, Film, Swinging along has How much, Stiffness, Damping and Limp for each of them. They are beside the other values of its bones, too.
- A tail or a braid of your own can do it as well: `bone.along` puts bones along a shape that is fixed to somebody.
- `bone.swing`, `bone.along` and `bone.swings` for scripts and the assistant.
- Who is in a saved film already stays as they were, until you add them again or give them bones with `bone.along`.

## [0.35.0] - 2027-01-01

Things move along a path: cars, birds, cameras and people. `./run.sh path` opens a car that winds around cones with turning wheels, a camera and a paper plane on paths of their own, and somebody who walks around a table.

- The menu Add has Path and Round path. Tab shows the points of a path, and each can be dragged in the view. E adds one, Ctrl+R puts some between, X deletes, F closes the path and Alt+N turns its way around.
- Select something and a path, then Go along a path in the menu Object. Nothing gets keys for that: when a point is moved, all of the movement changes at once, also while it plays.
- Properties, Object, Along a path says from which frame to which it goes, how softly it starts and stops, which part of the path, where it faces or what it looks at, how much it leans into bends, and how far beside, above or behind the path it is.
- Somebody walks, runs or sneaks along a path with the action Walk, to that path. Their feet stay where they are put.
- Turn its wheels, in the menu Object, has the wheels of a car turn by how far it goes. They do so with keys as well. The car of the library has holes in its hubs now, so that it can be seen.
- `object.add kind=Path`, `object.follow`, `object.unfollow`, `object.wheels`, `object.roll`, `path.set`, `path.point`, `path.remove` and `path.list` for scripts and the assistant.

## [0.34.0] - 2027-01-01

Movement from words: write what somebody does when no ready action fits, as "sneaks in and trips". `./run.sh words` opens a sample with five such movements.

- In the Actions, above the blocks, is a field for it: type and press Enter, and the character does it from the frame that is shown on. The menu Add has Do what you write for it too.
- The movements are made by Kimodo, NVIDIA's free model, on your own graphics card. `./run.sh get-motion` fetches it once, 9.3 GB, and builds the program for it. Nothing that you write leaves your computer, and films with it may earn money.
- "Limps forward, then sits down on the ground" is made as two parts that go over into each other. Write in English, for thirty seconds at most.
- It fits every character: steps are as long as the legs, feet that stand don't slide, and who falls lies on the ground and stays there until the next action. It can end at a place or at somebody.
- It is a block as any other action. Hands can hold something meanwhile, and faces have their moods.
- Another way, in Properties, makes the same words once more, otherwise. Undo brings the one before back.
- The file keeps each movement, so a film plays on any computer, also without Kimodo.
- `act=Do words=".."` for `action.add` and `action.set`, and `action.again`, for scripts and the assistant.

## [0.33.0] - 2027-01-01

Series: begin the next episode with the characters, sets, voices and look of this one. `./run.sh series` opens the film about the last cookie as the first episode.

- File, Next episode… leads to a new part of Properties, Film: Series. It says which series the film belongs to, which episode it is, and what happened in the ones before it.
- Begin episode 2 there opens a new film, with a file name of its own. Everybody stands where the first film began, and the sets, the light, the cartoon look, the cameras that you put there, the languages and the voices are the same. The shots, the actions and what was said begin anew.
- Untick who or what doesn't come along: characters, sets, the title and the credits, or the music. The title card gets the new title, and "Episode 1" on it becomes "Episode 2".
- The film before it stays as it is in its own file. If it has changes that aren't saved, BeeModel asks first.
- The assistant writes the script of the next episode from your idea, and knows the stories of the ones before. With the permission for files it can begin an episode too.
- For YouTube the title ends with the series and the number, as in "The red shoe | Kitchen mysteries 2", and the checklist names the playlist.
- The folder for YouTube is no longer called after the film that was open before.
- `film.next` for scripts, and `series=` and `episode=` for `film.set`.

## [0.32.0] - 2027-01-01

Music and songs for a film, made of a few words.

- + at Music in the Film has Make music…: say what it is like, or begin with a mood such as Sneaky or Chase. With words to sing it becomes a song.
- It is made in the background, for the whole film or one shot, and gets quieter while somebody speaks. Another like it makes a new one in its place.
- GroovaMusic makes it, on your own computer: `./run.sh get-music` fetches it once, 16 GB. It is for a graphics card of NVIDIA with 8 GB free.
- GroovaMusic is licensed for academic research alone. Whoever has the permission of Ant Group ticks that in the form; otherwise the list of sources warns before the film is published.
- `music.make` and `music.stop` for scripts and the assistant.

## [0.31.0] - 2027-01-01

Choose which program speaks in your films, now also Atlas TTS: a small English voice that is done at once.

- Edit, Settings, Text to speech has Kokoro, Supertonic and Atlas. The choice is kept for all films.
- It speaks for every character whose voice you didn't choose. Use it for everybody in this film changes the others too, and undo brings them back.
- `./run.sh get-voices atlas` fetches Atlas once, 10 MB. It is free, also for films that earn money, and works on your own computer, without a graphics card.
- Atlas has one voice. BeeModel makes it higher or lower for each character, so that they can be told apart. In other languages than English Supertonic speaks.
- The credits name Atlas when it is heard in the film.
- `app.speech` and `voice.all` for scripts, and `voice.all` for the assistant.
- An AI can have lines spoken in other languages than English too: until now it was told that those voices were missing.

## [0.30.1] - 2027-01-01

End puts what is selected on the ground.

- Its lowest point goes straight up or down to a height of 0, also when it is turned. Several objects go each for itself, a group stays together, and what hangs on an object goes along.
- It is in the menu Object as Put on the ground too, and `object.ground` for scripts and the assistant.

## [0.30.0] - 2027-01-01

Other languages and shapes: the same film in Dutch, French, German or 28 more languages, and upright for a phone. `./run.sh languages` opens the film about the last cookie in four languages.

- View, With the languages has a page for it. Add a language, translate what is said and written, by hand or with the assistant, and have it spoken. A click on a language shows the film in it, with its voices and titles.
- The pictures, the music and what everybody does stay the same. A shot gets longer where the words of a language need more time, and only in that language.
- When a line changes later, the page says which translations were made from the older words.
- `./run.sh get-voices languages` fetches the voices, 0.13 GB more. They are Supertonic 3: ten voices that speak all 31 languages, free, on your own computer. In English the voices that were there are still the usual ones.
- Language and shape, in the head of the Film, makes the picture wide, upright or square. Cameras that were chosen by name go where all still fits. Of a camera that you put there yourself a shot shows the part with those who speak in it, which Properties, Film, Shot changes. Back to the first shape, all is as it was.
- The page for a film has Language and Shape, for that film alone. Each of them makes one film for each language, in the background.
- The folder for YouTube can be made in a language and a shape as well. Subtitles, title and description in the other languages come with it, for under Languages in YouTube Studio.
- Subtitles in an upright picture are larger and higher, clear of the buttons on a phone.
- `language.add`, `language.tell`, `language.list`, `language.speak`, `language.show`, `language.own`, `language.remove`, `render.shape` and `shot.part` for scripts and the assistant, and `language=` and `shape=` for `render.film`, `render.package` and `render.leave`.

## [0.29.0] - 2027-01-01

Versions of a shot: try it in several ways, see them side by side, and keep the best. `./run.sh versions` opens a short film with one shot in three versions.

- View, With the versions shows all versions of the shot side by side. They play in step, and the bar above them goes through all at once. Use takes one into the film, Keep only drops the others, and undo brings them back.
- Another version, there or in the menu Shot, keeps the shot as it is and begins one more. Each version has its own camera, length, lines and words, and its own actions and movements. Each can have a name and a note.
- What isn't in use is out of the way: the scene and the film have only the version in use, and a .bee file keeps them all.
- Ask the assistant on that page for other ways. It tries each as a version, and sees all of them in one picture.
- Shots with versions show how many in the Film, and Properties, Film, Shot has Version to choose one.
- `version.add`, `version.use`, `version.set`, `version.keep`, `version.remove` and `version.list` for scripts and the assistant, and `check` with `versions` for an AI.

## [0.28.0] - 2027-01-01

A film can be left rendering: in the background, in a terminal, or by several computers together.

- Made, on the page for a film, is In this window or In the background. In the background it goes on when BeeModel is closed, and you can go on changing the scene. Several films go one after another.
- Properties, Render, In the background says how far each is, with Stop and Go on. One that was cut off, as by a power cut, goes on from its finished pictures.
- The folder for YouTube can be made in the background as well.
- `./run.sh make-film scene.bee film.mp4` makes a film in a terminal, on a computer without a desktop too.
- `./run.sh help-film FOLDER` on another computer makes some of the pictures, when both see the folder that the film goes into. Nobody waits for a computer that is turned off.
- `render.leave`, `render.left`, `render.left_stop`, `render.left_again` and `render.left_forget` for scripts and the assistant.
- The cat's whiskers are whole in rendered pictures; their ends were torn. A cat that is already in a saved film stays as it is until it is added again.

## [0.27.0] - 2027-01-01

Drafts: a cartoon is rendered about ten times sooner, and looks nearly the same. `./run.sh draft` opens the drawn film about the cookie with its pictures set to Draft.

- Made as, in Properties, Render, Quality, is Draft or Final. A draft follows no rays of light. It has the steps, shadows, lines of ink, motion blur and depth of focus that the final picture has.
- It needs no graphics card, and looks the same on every computer.
- What isn't a cartoon can be made as a draft too, with simpler light: to see how a film goes before it is made in full.
- Render, Film… asks for Draft or Final each time. The shots of both are kept apart, so that one doesn't undo the other.
- The assistant can make a draft of the film when you ask it for a quick one.
- `render.set quality=Draft`, and `quality=` with `render.start`, `render.film` and `render.package`.

## [0.26.0] - 2027-01-01

A library of sets and props. A kitchen, a living room, a street and a forest are ready to film in, with 62 things to put in them, and what you make yourself is kept for the next film. `./run.sh sets` opens a little film through three of them, with the library beside it.

### Sets

- Four to begin with: a kitchen, a living room, a street with houses and a shop, and a forest with a clearing and a campfire. Each has its own lights and its own light from all around, and is open to the front, where the cameras stand.
- A set comes into the film as a folder, beside the sets that are there. Everything in it is an object of its own, to move, colour or delete.
- Each has three free places on its floor, as "Kitchen Middle", to which characters can be sent.
- A set that the script only named gets its button: Choose a set for it.

### Props

- 62 of them: furniture, things for the kitchen, toys, houses, street lamps, a car, trees, rocks, a tent. A word finds them.
- Each takes another name, height and colour. Put it on, or beside, what is selected: it finds a free place there itself.
- Everything has its foot at its place, so that characters can hold it, walk to it and sit on it by its name.

### Your own

- Save keeps a set of your film, or whatever is selected, in the library with its materials. They are `.bee` files in `~/.local/share/beemodel-blood/sets` and `props`.

### By asking

- Ask for something, in the library: "three cups on the table", "a beach with palm trees". The assistant takes what the library has, puts it where you say, and builds what isn't there.
- `set.add`, `prop.add` with `on`, `beside` or `in`, `set.save`, `prop.save` and their lists. `character.add` has `in`, for the middle of a set.

### Besides

- The library has three pages: Characters, Sets and Props. Add has Set… and Prop….
- Who sits down on a chair with a back sits with the back to it, whichever side they come from.
- In a film that is drawn as a cartoon, what comes from the library is drawn like the rest.

## [0.25.0] - 2027-01-01

Motion blur. What is fast is smeared in the pictures of a film, as a film camera sees it, so it moves smoothly in place of jumping from picture to picture. `./run.sh blur` opens a little film of it: Mika runs by, sharp and with motion blur, and a camera swings round.

### Motion blur

- Properties, Film, Cartoon movement has Motion blur: None, A little, Usual or Strong. Usual is as film cameras have it. Each shot can have its own.
- Everything that moves is blurred, along the way that it really goes: characters and their arms and legs, things with keys, what falls, cloth, water and sparks, and their shadows. When the camera moves, what stands still is smeared.
- It works with the cartoon look: the lines of ink are smeared along with the colours.
- It works with drawings that stay for two frames or more: each is smeared as far as it goes until the next one. Cameras stay smooth.
- At the last picture of a shot it never looks into the next one, where somebody may stand elsewhere.

### In the film

- It is in films and in pictures by F12, made by the graphics card or by the processor: both give the same picture.
- A picture takes about as long as without it, as its rays are only shared out over the time.
- Where nothing moves the picture is exactly as sharp as before, and when you change the motion blur only the shots that look otherwise are made again.

### By commands

- `film.motion blur=1`, and `shot.add` and `shot.set` have `blur` for one shot. The assistant knows it too.

### Good to know

- Films that you made before stay sharp until you choose it.
- The view doesn't show it, also not while the film plays: press F12 for a picture of the moment.
- A picture with fewer than 16 samples gets up to 16 where something moves far, or you would see the single moments.

## [0.24.0] - 2027-01-01

Music and effects. Footsteps and bumps are heard by themselves, from what happens in the scene, and music gets quieter while somebody speaks. `./run.sh effects` opens a little film of it: Mika walks over five floors, and then things fall.

### Footsteps and bumps

- Whoever walks, runs, sneaks or jumps is heard each time a foot comes down. What is under the foot says how it sounds: wood, stone, grass, steel, snow and more.
- Things that fall are heard when they hit something, and louder when they are faster. What breaks is heard to break, and a door or a lift that stops all at once is heard too.
- The names of materials and things tell what they sound like. Sounds like, in Properties, Object, changes it: eleven materials, a sound of your own from a file, or none.
- Each character has shoes, boots, bare feet or paws for the ear, and Properties, Film makes all footsteps and all bumps louder or silent.
- BeeModel makes all these sounds itself. Nobody else has rights to them, so they are free for your films.

### Music

- Music in the film makes room for what is said: it goes down just before somebody speaks, and comes back after it. Makes room, among its values, says by how much.

### In the window

- The Actions show with thin lines when feet come down and when things hit each other, and the music in the Film is drawn as loud as it is heard.

### The AI

- The assistant knows that footsteps and bumps come by themselves, and can say what things sound like.

### By commands

- `sound.effects` and `sound.like`. `sound.add`, `sound.set` and `file.sound` have `room`, and `sound.list` tells all of it.

### Good to know

- Films that you made before get footsteps, bumps and quieter music under speech too. Properties, Film, Footsteps and bumps at 0, and Makes room at 0, make them sound as before.
- New music is at loudness 0.5 in place of 0.4, as it now goes down under speech.
- Steps are found for characters with the standard bones, as all in the library have them.

## [0.23.0] - 2027-01-01

Words in the picture. A film gets its title, credits, speech balloons and subtitles, drawn in cartoon letters right into the pictures. `./run.sh titles` opens the little film about the last cookie with all of them in it.

### Titles and credits

- Text, in the head of the Film, puts a title before the film, credits after it, or words between two shots. They stand on a card: a shot of one colour, with rings or rays if you like, that takes no time from the scene.
- A title or a text can also stand in any shot, over what happens there.
- Letters pop up one by one, fade in and out, roll through the picture, or are simply there. Colour, size, place and time are in Properties, Film, Shot.
- Credits write themselves: who plays in the film, and whose voices, sounds, models and pictures are in it. You can write your own instead.

### What is said

- Choose subtitles, balloons or both, for the whole film or for one shot. The words come from what the characters say, at the moment when they say it.
- A balloon looks for a place where it hides no face, and its tail points to who speaks. A narrator gets a box of their own.

### In the film

- You see all of it in the view while you work, and it is in films, in pictures by F12, and in the folder for YouTube.
- When you change only words, no shot is drawn again. A film that took a minute and a half to make had other subtitles in five seconds.

### The AI

- The assistant can write titles, credits, balloons and subtitles too, and sees them when it checks the shots.

### By commands

- `text.add`, `text.set`, `text.remove` and `text.list`, and `film.text said=Balloons`. `shot.add` and `shot.set` have `card`, `look` and `said`.

### Good to know

- The letters are for languages in Latin and Cyrillic writing; the large ones of titles are Latin only. Properties says so when a letter isn't there.
- The folder for YouTube still has subtitles that a viewer can switch on. With subtitles in the picture as well, the list in that folder reminds you.

## [0.22.0] - 2027-01-01

Camera moves by name. Ask for a close-up, a shot over the shoulder, a pan or a camera that follows, and the shot gets a camera that frames the character. `./run.sh camera` opens a little film of eight shots that are all made so.

### What it shows

- Camera, in the head of the Film, has eight views: wide shot, full shot, medium shot, close-up, extreme close-up, over the shoulder, all together, and through the eyes of somebody.
- It works for characters, with and without bones, and for things: select the thing first.
- The camera looks for a place where nothing is in the way, where the face is turned to it, and inside the room. It stays on the same side of two who talk as the shot before, so that they go on looking the same way.

### How it moves

- It stands still, follows, pans from one to another, moves in or out, goes around, or goes up. If you don't say how, it follows who would walk out of the picture, and otherwise stands still.
- Properties, Film, Shot has all of it, and also from which side, from how high, and with how much room around.

### Later changes

- The camera goes along when somebody does something else or stands elsewhere. Once you move it by hand it stays where you put it.
- Repair tries another side for the same view before it moves the camera in another way.

### The AI

- The assistant asks for cameras by these names, so it no longer has to work out places and angles.

### By commands

- `shot.camera` with `view`, `who`, `over`, `move`, `to`, `side`, `height` and `room`; `free=true` leaves the camera where it is.

### Good to know

- What falls by physics isn't followed, only what moves by keys or actions.
- If a view can't be seen well from anywhere, the camera goes to the best place there is, and the command says so.

## [0.21.0] - 2027-01-01

The AI checks its shots. BeeModel looks every shot through before the film is made, says what is wrong in centimetres, and repairs it: feet in the floor, faces that nobody sees, and heads that the picture cuts off. `./run.sh mistakes` opens a little film with a mistake in each shot but the first.

### The check

- Check, in the head of the Film, looks at all shots, at about one a second. Each shot gets a mark, and Properties, Film, Shot says what is wrong, with a button to the frame where it is worst.
- It finds feet in the floor or in a thing, feet above the floor, faces that are hidden, turned away, too small or outside the picture, heads that the edge cuts off, something right before the camera, and a camera that sees nothing.
- Only those who belong in a shot have to be seen: who speaks in it, and whom its description names.
- What you change takes the marks away, so an old one never stays.

### The repair

- Repair puts it right. Somebody who stands wrong is raised or lowered; a single foot comes up by bending the leg; and a camera goes as little as it can to where the face is seen. One undo takes all of it back.
- A camera that other shots use stays as it is, and the shot gets one of its own. Cameras and characters that move by keys go on moving.

### The AI

- A new tool, `check`, gives an AI what was measured and one picture with a frame of each shot through its own camera. It is told to use it before it asks for the film.
- Ask the assistant, in the Film, has it look, repair, and look again. It also sees what can't be measured, as a dull or empty picture.
- When an AI asks to make the film and the last check found something wrong, the question says so.

### By commands

- `shot.check` and `shot.repair` take `name`, or `all=true`.

### Good to know

- Arms that go through a body, and two who stand in each other, aren't measured. The assistant may see them in the picture.
- Whoever jumps, runs, dances or sits may be off the floor.

## [0.20.0] - 2026-12-31

Squash, stretch and timing. Whoever jumps gets long in the air and flat where they land, balls bounce like rubber, and the film has a new drawing only at every second frame, as drawn cartoons do. `./run.sh squash` shows it beside the same without it.

### Squash and stretch

- The actions Jump, Walk, Run, Sneak, Sit and Dance have a value Squash: 0 is none, 1 is usual, and 2 is wild. The body stays as large as it was: it gets thinner when it gets longer. With it a jump also begins with a deeper crouch and hangs longer at its top.
- Things that fall by physics or move by keys have it too, among their values in Properties. They are flat where they hit something and long where they are fast, by themselves; the way they fall stays the same.
- Properties, Film, Cartoon movement turns it on or off for all that moves.

### Timing

- Drawing, at the same place, says for how many frames each drawing stays: one, two, three or four. A shot can have its own.
- Cameras still move at every frame, and each shot begins with a new drawing.
- It shows while it plays and in films. When it stands still, you see each frame as it is, so keys go where you see them.
- A film in which the camera stands still is made about twice as fast on every second frame, since each picture is made once.

### By commands

- `film.motion` sets both for all of the film, `action.add` and `action.set` have `squash`, as has `object.set`, and `shot.add` and `shot.set` have `every`. The assistant knows them.
- `.bee` files keep it all. Earlier versions open them: characters are squashed there too, as those are ordinary keys, but things aren't, and every frame has a new drawing.

### Good to know

- Turning it on for all is for what moves then. An action that you add later begins without it.
- Cloth, soft bodies and shapes that bones bend aren't squashed as things.

## [0.19.0] - 2026-12-31

Hands and feet that reach. Characters take a cup from the table, drink, and hand it to somebody; their feet stand on steps and hills, and their eyes follow who comes. `./run.sh hands` opens a little story with all of it.

### Hands

- Hold takes a thing, carries it along while they walk, sit or drink, and puts it down at its end: back where it was if that is within reach, or down before them. Put on, in Properties, has it put on top of something else, or at a place.
- Large things are taken with both hands, and long ones such as a broom where the hand is. They bend, turn and go down on their knees as far as it takes.
- When somebody else takes the thing before it is put down, it goes from hand to hand.
- Drink brings what is held to the mouth and tips it.
- Reach lays a hand on something, or on somebody's shoulder, and keeps it there when that moves.
- What is too far away stays where it is, and Properties says by how much it is out of reach. The commands say it too.
- Move the thing by hand before they take it, and they take it there; move it after they put it down, and they put it there.

### Feet and eyes

- Whoever walks, sneaks, runs, jumps or stands does so on what is below: steps, slopes and hills. Feet go over the edges of steps, and nothing has to be set for it.
- Look, Point, Reach and Hold turn the eyes too, and Glance only them. They follow whoever walks past.
- The dials Aside and Up of a face move the eyes farther than before.

### By commands

- `action.add` has the new acts Hold, Drink, Reach and Glance, and `onto` for where Hold puts something. The assistant knows them.
- `.bee` files keep it all. Earlier versions open them, and leave out the new actions; the thing still moves as it did, by its keys.

### Good to know

- A walk goes up a step as high as half a leg, and not through walls: it doesn't look for a way around things.
- Hands have no fingers that close, so a hand lies against what it holds.
- Two people who stand close and bend to each other can touch: a little more room between them helps.

## [0.18.0] - 2026-12-31

The cartoon look. Things can be drawn instead of lit: their colours in a few flat steps, with lines of ink around them. `./run.sh cartoon` opens the film about the cookie like that.

### Colours and lines

- Properties, Material, has Cartoon: Cartoon look gives three steps and a line. Steps goes from 2 to 6, Darkest step says how deep the shadows are, and Ink line and Ink colour are for the line. Each material has its own, and Like this for all gives everything the same.
- Render, Cartoon look for all turns the whole scene into a cartoon and back. Colours stay what they are.
- Lines go around things, where one thing touches another, and along sharp bends. They are finer on small things, such as eyes, and on what is far away.
- The shadows of things fall as flat patches with a sharp edge, and lamps still give their colour.

### Where it shows

- The 3D view shows it in Material and Rendered, and pictures and films have it. The graphics card and the processor draw the same.
- What is drawn has no grain, so it needs few samples: 12 to 16 are enough for smooth edges.
- `.bee` files keep it. Earlier versions open such a file and leave it out, and so do GLB, OBJ and STL files.
- `material.cartoon` does it by a command, for what is selected or with `all=true`, and `object.set` has `steps`, `darkest`, `ink` and `ink_color`. The assistant knows them too.

### Good to know

- What is drawn throws back no reflections, and glass that is drawn isn't clear. Mirrors and glass that aren't drawn show drawn things in flat colours, but without their lines.
- The sun in a photograph all around makes no sharp shadows on drawn things; a Sun light does.

## [0.17.0] - 2026-12-31

Ready for YouTube. BeeModel knows where the things in a film come from, and puts all that an upload needs in one folder. `./run.sh youtube` opens the film about the cookie with that in sight. Uploading stays with you.

### Where things come from

- Properties, Film, has Where things come from: each model, picture, sound and voice in the film, with who made it, its page and its licence. A dot says how it stands: green is fine, orange is to be looked at, red may not be published.
- Files that say it themselves fill it in: GLB files, also as Sketchfab gives them, the tags of music, and the author in Blender files. The ready characters, the sample music and the voices of Kokoro are known already.
- For the rest a click opens it, and Licence has the usual ones to choose from. BeeModel knows what Creative Commons licences ask for, and warns of those that forbid earning money or changes. It is a help, and no legal advice.
- `film.credits` prints the credits, `source.list` all that is known, and `source.set` changes it.

### The folder

- For YouTube, below it, and Render, Folder for YouTube… make the film and a folder with it, a thumbnail, subtitles, the title, the description with the credits below it, the credits alone, and `checklist.txt`: what to look at first, and what YouTube will ask.
- Any frame can be the thumbnail: Take this frame. Without that it is the middle of the longest shot.
- The folder is written over only when you say so, and other files in it stay. Shots that look as before aren't made again.
- The assistant can ask for the folder instead of only the film.

### Mended

- Two different pictures of the same name, such as two called `wood.png`, are kept apart now.

## [0.16.0] - 2026-12-31

The whole film. The shots are made one after another and put together as one video with its sound, and only what changed is made again.

### Making it

- Render, Make a film… goes shot by shot for MP4, MOV, MKV and WebM. The render page lists the shots: which are done, how far this one is, and which wait.
- Each shot is kept in a folder beside the film, such as `film.parts`. When the film is made again, shots that look as before are taken from there. That goes by what is in the picture, not by a list of changes, so undo, saving and opening again make no difference.
- A new sound, voice or piece of music needs no new pictures, unless mouths move with it.
- A film that was stopped, or cut off by a crash, goes on with the frame where it was.
- A film that was there already stays as it is until the new one is whole.
- "Shots that look as before" in the form makes all of them again.

### The assistant

- The assistant, and other AI programs of yours, can have the film made. It asks each time: a line at the bottom says how many shots, how long, how large and where to, with Make film and No. Nothing starts before you say yes.
- It can wait for the film, tell how far it is, and stop it.

### Mended

- A film made by a script of the window (`--do`) ended after ten minutes, with only the frames that were ready by then. It is now made to its end.

## [0.15.0] - 2026-12-31

Voices and sound. `./run.sh voices` opens the film about the cookie with its lines spoken, somebody who tells how it begins, and music: Shift+Space plays it.

### Voices

- The lines of the script are spoken aloud, each character with a voice of its own, and the mouths follow. Forty voices: American and British English, French, Spanish, Italian, Brazilian Portuguese and Hindi. There is no Dutch one yet.
- They are made on your own computer by Kokoro, a free model that films may use, also those that earn money. `./run.sh get-voices` fetches it once, about 0.4 GB. Nothing that is said goes to anybody else.
- Properties has for everybody in the film who speaks for them, how high, how fast and how loud, and a button to listen. The narrator has a voice too.
- A shot that is too short for what is said in it gets longer by itself. Only lines that changed are spoken anew.
- The assistant chooses the voices and has the lines spoken.

### Sounds and music

- Sounds of a scene are blocks above the characters in the Actions, and music is a block below the shots in the Film: drag them, drag their ends, and see the sound in them. WAV files are read as they are, and MP3, OGG, FLAC and M4A by ffmpeg.
- How loud, how it comes in and fades out, and where in the sound it begins are in Properties. A sound that is shorter than its block begins again.
- Sounds are kept in the `.bee` file.

### Hearing it

- Playing the scene or the film plays its sound, in time with the picture. The loudspeaker beside the play button turns it off, and Volume here in Properties says how loud it is.
- Films have their sound: MP4, MOV and MKV as AAC with 48,000 samples a second, as YouTube asks for, and WebM as Opus. Numbered pictures get a WAV file beside them, and a name that ends with .wav makes the sound alone.

Earlier versions of BeeModel show such a file without its sounds, and say before they write over it that it holds more than they know.

## [0.14.0] - 2026-12-31

Talking faces. `./run.sh faces` opens a little film in which three characters talk about a cookie: Shift+Space plays it.

### Faces

- All eight characters of the library have faces that move: a mouth with lips, teeth and a tongue, eyelids that shut and open wide, brows and cheeks. Pip's beak opens, Otto's moustache goes along, and Nib's face is made of light.
- Twelve sliders in Properties for whoever has a face, each with keys: how open and broad the mouth is, the smile, the lids, the brows, and where the eyes look. Eleven moods set them all at once, as Happy, Angry, Surprised or Sleepy.
- Moods, blinking and winking are actions too, on two lines of their own in the Actions, and mix with walking and waving.
- Say, a new action: the mouth goes through the sounds of the words, shuts for an m, a b or a p, and is round for an o. It works from how words are written, so it does for any language, and takes as long as saying them does.
- On the script page, Say all the lines has everybody say their lines in their shots, one after the other.
- Follow a voice takes a WAV file: the mouth opens as the voice gets louder, rests where it is silent, and the action lasts as long. The mouth shapes of Rhubarb Lip Sync (TSV or JSON) are taken as well. The sound itself isn't played yet.
- Give a face, in the library, puts a moving face on a character of your own, on one that was made with an earlier version, or on any other thing.
- The assistant gives moods, has characters say their lines, and sets faces.

A GLB file has faces as they are at the frame that is shown. Earlier versions of BeeModel show them at rest, and say that the file has more than they know.

## [0.13.0] - 2026-12-31

Ready actions. `./run.sh actions` opens a scene with three friends who do everything by them.

### Actions

- Nineteen actions for every character with the standard bones. All of the body: stand, walk, run, sneak, turn, jump, sit, dance and bow. Arms and head, meanwhile: wave, point, nod, shake, look, clap, cheer, shrug, talk and think.
- The Actions, a new editor below the view (View, With the actions): each action is a block in time. Drag it to another time, drag its end to make it longer, and click it for its values in Properties. Each blends into the next one, for as long as you say.
- Say where to by name: somebody walks to a character or a thing and stops before it, sits on it, points or looks at it. When that is moved, they go where it is then. A place in numbers works too.
- Feet stay where they are put. Small characters take quick steps, and a walk takes as long as the way needs.
- Move a character by hand, and its way ends there, or begins there if it hasn't gone anywhere yet.
- The assistant says who does what, when and where to, and is told where they are then. It asks first before it changes what you had them do.
- Turn into keys makes ordinary keys of the bones of it all, to change by hand. Files have those keys in any case, so a GLB file and earlier versions of BeeModel show the same movement.

### Characters

- Trousers don't stay on the ground any more when a foot leaves it.
- Each character that comes from the library has a colour of its own in the lists.

## [0.12.0] - 2026-12-31

A library of characters. `./run.sh characters` opens a scene with all eight of them, moving.

### Characters

- The library, a new editor: Mika, Nora, Otto, Oslo the bear, Miso the cat, Fern the rabbit, Nib the robot and Pip the chick, each with a picture. Give one a name, a height and colours of your own, and add it to the film.
- They all have the same seventeen bones with the same names, such as Hip, Arm.L and Foot.R, so a movement made for one fits all.
- Save a character of your film with its bones and materials, and use it in another one. Each is an ordinary `.bee` file in a folder of your own. What you take out of the library goes to a folder beside it, and isn't deleted.
- Put bones in what is selected gives a figure that you made yourself the same bones.
- Who is still to be made can be chosen from the library: from the script page, and from the page Film in Properties. They get the name and the place that the film has for them.
- The assistant knows the library, adds characters from it, and can give them colours.
- A button in the head of a 3D view hides the bones.

## [0.11.0] - 2026-12-31

From an idea to a script. `./run.sh script` opens the page with the small film in it.

### The script page

- The Script, a new editor: the idea, the title and the story of the film, its characters and sets, and below them every shot, by scene. All of it can be typed in.
- Give it an idea and how long the film should be, and the assistant writes the script and the list of shots. One undo takes all of it back.
- Change it asks the assistant for a change, of the whole script or the shot that is looked at. What touches your own words comes as a proposal, with what is different marked in the script, to accept or to reject.
- What is said belongs to a shot, each line to a character or to the narrator.
- A shot too short for what is said in it says so, and one click makes it long enough.
- Characters and sets can be in the script before they are made. The page and Properties say which ones still are to be made.
- As long as nothing moves yet, the shots after a longer one make room for it.
- Copy as text puts the script on the clipboard.

### Changed

- What the last version called the script of a film is now its story. Films of the last version open; the last version can't read the shots of films of this one.
- In commands, `film.set script=` is now `film.set story=`.

## [0.10.0] - 2026-12-31

The first step to making cartoons: a `.bee` file can hold a whole film. `./run.sh film` opens a small one to try.

### Films

- A film has a title, a script, characters, sets and shots, all in one file. Characters and sets are folders: change a character once, and it is changed in every shot.
- A shot shows some frames of the scene by one camera, with its own set and only those who are in it.
- The Film, a new editor below the view: the shots in their order. Drag them to another place, drag their end to make them longer, cut them in two, and click who is in which.
- Shift+Space plays all shots one after the other, each through its camera.
- Make a film… renders the shots in their order into one video.
- Properties has a tab Film, with room for a script of many lines.
- The assistant can read the film, write its script, give roles and make shots.

## [0.9.0] - 2026-12-31

The first version of BeeModel in Blood with a number. The main parts of the Rattle edition are rebuilt, and it opens Rhino files, which no earlier edition did. From here on it is improved in small versions.

### Modeling

- Mesh editing with Blender's keys: extrude, inset, bevel, loop cut, knife, fill, dissolve, merge and proportional editing.
- Mirror, Array, Solidify, Subdivision, Bevel, Boolean, Decimate, Remesh and Smooth by angle as modifiers. A Boolean can round the edges that it makes.
- Sculpting with ten brushes, a mirror and a mask, on faces that come and go under the brush.
- Sketches with sizes and rules, and solids of them with rounded or cut edges.

### Materials and pictures

- Materials with names, several on one object, with pictures or made of nodes.
- Unwrapping, a UV editor, and painting on the object itself.
- Pictures and films that follow rays, on the graphics card or on the processor, also live in the view.

### Movement and physics

- Keys, a Timeline and a curve editor. Bones, with weights that can be painted.
- Things that fall, joints and motors, things that break, cloth, soft bodies, particles, liquids and wind.

### Files

- Reads Blender (4.1 to 5.3), Rhino (.3dm), GLB, glTF, OBJ, STL and STEP files. Writes GLB, OBJ, STL and STEP.
- `.bee` scenes go both ways between this and the Rattle edition.
- Autosave into a copy, which brings work back after a crash.

### AI

- An assistant in the window, through your own Claude Code, and an MCP server for other AI programs. What would change your own things is shown first.

### Not here yet

- Of the Rattle edition: writing Blender files, the search for commands, the panel that changes the numbers of the last action, keys of your own, and finer modifiers for pictures only.
