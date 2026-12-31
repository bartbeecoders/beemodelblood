# Changelog

What each version of BeeModel in Blood brought. The number is in `BeeModel/app/src/version.blood`; the website shows this file.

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
