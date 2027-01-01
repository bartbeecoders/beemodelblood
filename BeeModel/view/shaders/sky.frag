#version 460
#extension GL_GOOGLE_include_directive : require
#include "common.glsl"
#include "pictures.glsl"
// The sky of a time of day, where nothing else is.
layout(location=0) out vec4 o;
#include "heaven.glsl"
void main() {
    const vec2 p = (gl_FragCoord.xy - cam.rect.xy) / cam.rect.zw * 2.0 - 1.0;
    const vec4 a = cam.inv * vec4(p.x, -p.y, 0.9, 1), b = cam.inv * vec4(p.x, -p.y, 0.1, 1);
    o = vec4(pow(heaven(normalize(b.xyz / b.w - a.xyz / a.w), 0.0), vec3(1.0 / 2.2)), 1);
}
