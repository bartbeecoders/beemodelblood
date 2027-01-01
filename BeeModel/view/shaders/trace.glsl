// What the GPU's tracer reads, as trace.c and plan.rt write it. It is the same tracer as in render/src, line by line where
// that is possible: with the same dice both make the same picture.
#extension GL_EXT_buffer_reference : require
#extension GL_EXT_buffer_reference_uvec2 : require
struct Thing { vec4 to0, to1, to2, back0, back1, back2; uvec2 vertices, triangles; uint matter, lamp, round, rays; vec4 size, cover; uvec2 map; uint wear, soaks; uvec4 own; vec4 way; }; // own: of which object it is, from 1, about how large that is in metres (a float) and its number for flaws; way: what its colour is multiplied by, and how much rougher it is; cover: as in common.glsl; but for a mesh with a map in its middle two where that is; map: where that is too, or 0, for the net of nodes that it wears; round: 1 smooth, 3 fur, and the last of size how far that reaches from the object; soaks: how much rain and snow do to it, and from its 9th bit on whose it is: see props.blood
struct Matter { vec4 base, glow, clear, more, toon, ink, deep, flaws; }; // deep: how far light goes in there for each colour, in metres, and how much does; flaws: how round its edges are, in metres, its smudges and its dirt; metallic; roughness; ior, glass, coat, its roughness; alpha, and where its tables begin: skin, glass from outside, from inside; how it is drawn: steps, the darkest, how broad its line is, how much brighter the picture gets; that line's colour, and how broad it is at most, in metres
struct Lamp { vec4 at, x, y, dir, color, cone; }; // kind; size; glow; area; first triangle; how many of those; twice the kinds of rays that see it, + 1: it has holes
layout(buffer_reference, std430) readonly buffer Things { Thing v[]; };
layout(buffer_reference, std430) readonly buffer Matters { Matter v[]; };
layout(buffer_reference, std430) readonly buffer Lamps { Lamp v[]; };
layout(buffer_reference, std430) readonly buffer Numbers { float v[]; };
layout(buffer_reference, std430, buffer_reference_align = 4) readonly buffer Words { uint v[]; };
struct Grain { vec4 light; uvec4 hint; }; // the sum of all rays and how many; then means: colour, direction, the light squared, and how far it is
layout(buffer_reference, std430) buffer Grains { Grain v[]; };
layout(buffer_reference, std430) readonly buffer Cleans { uvec2 v[]; };
layout(buffer_reference, std430) readonly buffer Job {
    uvec2 tree, things, matters, lamps, numbers, sky, parts, rows, nets, spare;
    vec4 eye, right, up, back;  // flat; half of the picture; the same; lens
    vec4 plain, turn;           // the sky, and where it is sharp; of the photograph: sine, cosine, strength, mean
    uvec4 size, grid;           // w, h, bounces, lamps; of the photograph: w, h, and of its tables
    uvec4 flags;                // a photograph is there, it is one of light, something lets light pass; what is nearer than this (a float) the camera doesn't see
    vec4 fog, mist;             // its colour, and how thick it is, or 0; how high it lies, from where on, and how much lamps shine in it
    vec4 clear;                 // 0, or 1 and how dark the shadow is on the ground that isn't there; and how high that lies
};
#include "unfold.glsl"
