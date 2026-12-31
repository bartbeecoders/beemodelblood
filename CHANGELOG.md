# Changelog

What each version of BeeModel in Blood brought. The number is in `BeeModel/app/src/version.blood`; the website shows this file.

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
