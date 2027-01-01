// What of the sky is that way. `rough`: how much around it, too.
vec3 heaven(vec3 d, float rough) {
    const vec2 at = vec2(0.5 - atan(d.y, d.x) / 6.2831853, acos(clamp(d.z, -1.0, 1.0)) / 3.1415927);
    return textureLod(pictures[nonuniformEXT(int(cam.sun.w) - 1)], at, rough * 8.0).rgb;
}
