struct Object { vec4 row0, row1, row2; vec3 color; float state; vec4 surface, cover, wear; }; // state: 0, 1 selected, 2 active too, + 4 times which object it is; surface: metallic, roughness, what it glows in (packed), how much is seen through it; cover: its picture + 1 and how it lies (packed), how often that fits into a metre across and up, its turn; wear: where in `nets` the net of nodes is that it wears, or 0; how it is drawn, in what colour its ink is, as toon_of and ink_of have it, and how broad its line is at most, in metres; of fur in place of that (packed) the object of its skin and how many millimetres it reaches
layout(set=0, binding=0, std430) readonly buffer Objects { Object objects[]; };
layout(set=0, binding=9, std430) readonly buffer Nets { uint nets[]; };
layout(set=0, binding=1, std140) uniform Camera {
    mat4 vp, inv;
    vec4 rect;  // of the view, in pixels
    vec4 lens;  // 1 without perspective; its reach, or what is nearest; how far the target is; the grid's normal: 0 X, 1 Y, 2 Z
    vec4 eye;   // where it is, or which way it is without perspective; below 0 wireframe, by how wide a line is, 1 solid, 2 materials
    vec4 sun;   // towards the sun or the moon of the sky; and which picture that sky is, + 1, or 0: there is none
    vec4 sunlight; // what it gives; and 1 if the sky is drawn
    vec4 air;   // what comes from all around on the whole
    vec4 fog;   // its colour, and how thick it is, or 0
    vec4 mist;  // how high it lies, from where on, and how much the sun shines in it
} cam;
// How something is drawn: in how many steps, or 0; how light the darkest is; how broad its line, in pixels of a picture of 1080 lines. Two bits between say how much rain and snow do to it.
vec3 toon_of(uint w) { return vec3(float(w & 7u), float(w >> 3 & 1023u) / 1023.0, float(w >> 16) / 1024.0); }
bool is_fur(Object o) { return (floatBitsToUint(o.wear.y) & 32768u) != 0u; } // thin strips that look as they were told, from both sides
vec3 ink_of(uint w) { return vec3(float(w & 1023u), float(w >> 10 & 1023u), float(w >> 20 & 1023u)) / 1023.0; }
vec3 placed(Object o, vec3 p) { vec4 q = vec4(p, 1); return vec3(dot(o.row0, q), dot(o.row1, q), dot(o.row2, q)); }
float away(float depth) { return cam.lens.x > 0.5 ? (0.5 - depth) * 2.0 * cam.lens.y : cam.lens.y / max(depth, 1e-9); }
#include "unfold.glsl"
