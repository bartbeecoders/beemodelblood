# Changelog

What each version of BeeModel in Blood brought. The number is in `BeeModel/app/src/version.blood`; the website shows this file.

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
