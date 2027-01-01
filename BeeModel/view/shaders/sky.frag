#version 460
#extension GL_GOOGLE_include_directive : require
#include "common.glsl"
#include "pictures.glsl"
// The sky of a time of day, where nothing else is, and the fog in front of it or of nothing.
layout(location=0) out vec4 o;
#include "heaven.glsl"
#include "haze.glsl"
void main() {
    const vec2 p = (gl_FragCoord.xy - cam.rect.xy) / cam.rect.zw * 2.0 - 1.0;
    const vec4 a = cam.inv * vec4(p.x, -p.y, 0.9, 1), b = cam.inv * vec4(p.x, -p.y, 0.1, 1);
    const vec3 d = normalize(b.xyz / b.w - a.xyz / a.w);
    const vec4 h = haze(cam.eye.xyz, d, 1e5);
    o = cam.sun.w > 0.5 ? vec4(hazed(pow(heaven(d, 0.0), vec3(1.0 / 2.2)), h), 1) : vec4(pow(h.rgb / max(1.0 - h.a, 1e-6), vec3(1.0 / 2.2)), 1.0 - h.a);
}
