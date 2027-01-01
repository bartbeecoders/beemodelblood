// Fog in the view, as `hazed` in render/src/fog.blood has it, but without lamps. What is left of what is `far` away that way, and in front the light of the fog.
vec4 haze(vec3 from, vec3 dir, float far) {
    if (!(cam.fog.w > 0.0) || cam.lens.x > 0.5) return vec4(0, 0, 0, 1);
    float thick = cam.fog.w, less = 0.0;
    if (cam.mist.x > 0.0) { thick *= exp(clamp(-(from.z - cam.mist.y) / cam.mist.x, -20.0, 6.0)); less = dir.z / cam.mist.x; }
    const float t = min(far, 1e5), k = less * t;
    const float left = exp(-clamp(abs(k) < 1e-4 ? thick * t : thick * (1.0 - exp(min(-k, 60.0))) / less, 0.0, 40.0));
    const float a = max(1.25 - dot(cam.sun.xyz, dir), 1e-4);
    // Whether the sun gets there isn't known here, so it shines no stronger than in the world, and never so much that a room seen against it is lost.
    vec3 light = cam.fog.rgb * (cam.air.rgb + cam.sunlight.rgb * (min(cam.mist.z, 1.0) * 0.0596831 / (a * sqrt(a))));
    light *= min(1.0, 0.75 / max(max(light.r, light.g), max(light.b, 1e-6)));
    return vec4(light * (1.0 - left), left);
}
vec3 hazed(vec3 shown, vec4 h) { return h.a >= 1.0 ? shown : pow(pow(shown, vec3(2.2)) * h.a + h.rgb, vec3(1.0 / 2.2)); }
