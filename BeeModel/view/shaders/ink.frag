#version 460
#extension GL_GOOGLE_include_directive : require
#extension GL_EXT_samplerless_texture_functions : require
// Lines of ink around what is drawn with them, where `inked` in render/src/toon.blood has them: on what is nearer, where something
// else begins or where it bends.
#include "common.glsl"
#include "oct.glsl"
#include "haze.glsl"
layout(set=0, binding=10) uniform utexture2D there; layout(set=0, binding=3) uniform texture2D depth;
layout(location=0) out vec4 o;
struct Dot { uint id; vec3 at, looks, flat_; float ink, reach; bool fur; };
vec3 place(ivec2 p, float d) { vec2 f = (vec2(p) + 0.5 - cam.rect.xy) / cam.rect.zw * 2.0 - 1.0; vec4 q = cam.inv * vec4(f.x, -f.y, d, 1); return q.xyz / q.w; }
float broad(uint id) { return id == 0u ? 0.0 : toon_of(floatBitsToUint(objects[id - 1u].wear.y)).z * cam.rect.w / 1080.0; }
Dot dot_at(ivec2 p) {
    const uvec2 w = texelFetch(there, p, 0).xy;
    Dot d; d.id = w.x; d.reach = 0.0; d.fur = false;
    if (w.x == 0u) { d.at = d.looks = d.flat_ = vec3(0); d.ink = 0.0; return d; }
    const vec4 e = unpackSnorm4x8(w.y);
    d.looks = unoct(e.xy); d.flat_ = unoct(e.zw); d.at = place(p, texelFetch(depth, p, 0).r); const float each = length(place(p + ivec2(1, 0), texelFetch(depth, p, 0).r) - d.at);
    if (is_fur(objects[w.x - 1u])) { const uint skin = floatBitsToUint(objects[w.x - 1u].wear.w); d.fur = true; d.reach = float(skin >> 16) * 0.001; if ((skin & 0xffffu) != 0xffffu) d.id = (skin & 0xffffu) + 1u; }
    d.ink = min(broad(d.id), objects[d.id - 1u].wear.w / max(each, 1e-20));
    return d;
}
// How far one line's width reaches there, in metres.
float across(ivec2 p, Dot a) { const float d = texelFetch(depth, p, 0).r; return length(place(p + ivec2(1, 0), d) - a.at) * max(a.ink, 1.0); }
// Whether `a`, which has a line, has it because of `b`.
bool ends(Dot a, Dot b, float wide) {
    if (b.id == 0u) return true;
    const vec3 d = b.at - a.at, view = cam.lens.x > 0.5 ? cam.eye.xyz : normalize(cam.eye.xyz - a.at);
    // Not at each strand, but around the whole coat.
    if ((a.fur || b.fur) && length(d) < wide * 3.0 + max(a.reach, b.reach) * 2.0) return false;
    if (max(abs(dot(d, a.flat_)), abs(dot(d, b.flat_))) > wide * 3.0) return dot(d, view) < 0.0;
    if (a.id != b.id) return !(b.ink > 0.0) || a.id < b.id;
    if (dot(a.looks, b.looks) < 0.5) { const float x = dot(a.looks, view), y = dot(b.looks, view); return x > y || (x == y && a.looks.z >= b.looks.z); }
    return false;
}
void main() {
    const ivec2 p = ivec2(gl_FragCoord.xy), low = ivec2(cam.rect.xy), high = low + ivec2(cam.rect.zw) - 1;
    const Dot here = dot_at(p);
    float a = 0.0; uint whose = here.id; vec3 where = here.at;
    if (here.ink > 0.0) {
        // Of a line that is very broad not each pixel is looked at.
        const float wide = across(p, here); const int r = int(min(ceil(here.ink + 0.5), 8.0)); const float each = max(1.0, (here.ink + 0.5) / 8.0);
        for (int y = -r; y <= r; y++) for (int x = -r; x <= r; x++) {
            const vec2 by = vec2(x, y) * each;
            const float c = clamp(here.ink + 1.0 - length(by), 0.0, 1.0) * min(here.ink, 1.0);
            if (c <= a || (x | y) == 0) continue;
            const ivec2 q = p + ivec2(round(by));
            // What is beyond the view isn't known.
            if (any(lessThan(q, low)) || any(greaterThan(q, high))) continue;
            if (ends(here, dot_at(q), wide)) a = c;
        }
    }
    // The pixels at an edge show a little of both sides.
    if (a < 0.5) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
        if ((x | y) == 0) continue;
        const ivec2 q = clamp(p + ivec2(x, y), low, high);
        const Dot b = dot_at(q);
        const float c = (1.5 - length(vec2(x, y))) * min(b.ink, 1.0);
        if (c > a && b.id != here.id && ends(b, here, across(q, b))) { a = c; whose = b.id; where = b.at; }
    }
    if (a <= 0.0) discard;
    const vec3 off = where - cam.eye.xyz;
    o = vec4(hazed(ink_of(floatBitsToUint(objects[whose - 1u].wear.z)), haze(cam.eye.xyz, normalize(off), length(off))), a);
}
