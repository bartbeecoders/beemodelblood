// What rain and snow do to what they get to, as soaked.blood has it: `NET(0)` says where in the nets that begins, or 0. `drawn`: it has steps of colour.
float tangled(int x, int y) { uint h = uint(x + 1000000) * 0x8da6b343u ^ uint(y + 1000000) * 0xd8163841u; h = (h ^ h >> 13) * 0x9e3779b1u; return float((h ^ h >> 16) & 0xffffffu) / 16777216.0; }
float spotted(vec2 p) {
    const vec2 f = floor(p), t = p - f, u = t * t * (3.0 - 2.0 * t); const int a = int(clamp(f.x, -9e5, 9e5)), b = int(clamp(f.y, -9e5, 9e5));
    return mix(mix(tangled(a, b), tangled(a + 1, b), u.x), mix(tangled(a, b + 1), tangled(a + 1, b + 1), u.x), u.y);
}
float soak_word(uint at, uint k) { return uintBitsToFloat(NET(at + k)); }
float open_at(uint w, vec3 at) {
    const float n = soak_word(w, 5u); const vec2 p = (at.xy - vec2(soak_word(w, 2u), soak_word(w, 3u))) * soak_word(w, 4u) - 0.5;
    if (!(p.x >= 0.0 && p.y >= 0.0 && p.x < n - 1.0 && p.y < n - 1.0)) return 1.0;
    const uvec2 i = uvec2(p); const vec2 t = p - vec2(i); const float least = (at.z + 0.25 - soak_word(w, 6u)) / soak_word(w, 7u);
    float sum = 0.0;
    for (uint k = 0u; k < 4u; k++) {
        const uint c = (i.y + k / 2u) * uint(n) + i.x + k % 2u;
        const uint high = NET(w + 12u + c / 2u) >> (c % 2u) * 16u & 0xffffu; // 0: nothing is there
        if (high == 0u || float(high) <= least) sum += (k % 2u == 0u ? 1.0 - t.x : t.x) * (k / 2u == 0u ? 1.0 - t.y : t.y);
    }
    return sum;
}
// Drops on a pane, `p` across and up on it in metres: some that sit there until others come, and some that run down and leave a wet way. Where in a drop it is, from -1 to 1 both ways, and how much of one there is.
vec3 drops(vec2 p, float time, float much, bool drawn) {
    vec3 r = vec3(0);
    for (int k = 0; k < 2; k++) {
        const float s = (k == 0 ? 0.055 : 0.034) * (drawn ? 1.7 : 1.0); const vec2 q = p / s, c = clamp(floor(q), -8e5, 8e5);
        const int x = int(c.x), y = int(c.y) + k * 7919;
        const float own = tangled(x, y), turn = time * (0.05 + 0.09 * own) + own * 17.0, n = floor(turn), age = turn - n;
        const int z = (int(n) % 997) * 131;
        if (tangled(x + z, y + 31) > min(0.5 * much, 0.85)) continue;
        const float big = (0.17 + 0.14 * tangled(x + z, y + 11)) * min(age * 25.0, 1.0) * (1.0 - 0.5 * age);
        const vec2 d = (q - c - 0.3 - 0.4 * vec2(tangled(x + z, y + 57), tangled(x + z, y + 93))) / max(big, 1e-4);
        if (dot(d, d) < 1.0) r = vec3(d, 1);
    }
    const float w = drawn ? 0.17 : 0.11, q = p.x / w, c = clamp(floor(q), -8e5, 8e5); const int x = int(c);
    const float own = tangled(x, 4001);
    if (tangled(x, 4002) < 0.3 + 0.4 * much) {
        const float tall = 0.9 + 0.9 * own, gone = time * (0.10 + 0.16 * tangled(x, 4003)) + 0.045 * sin(time * (1.1 + own) + own * 40.0);
        const float at = (p.y + gone) / tall + own * 7.0, high = (at - floor(at)) * tall, big = 0.011 * (0.8 + 0.5 * own) * (drawn ? 1.6 : 1.0);
        const float aside = (q - c - 0.5 - 0.22 * sin(p.y * 9.0 + own * 30.0)) * w;
        const vec2 d = vec2(aside / big, high / (big * 1.3) - 1.0);
        const float thin = big * 0.5 * (1.0 - high / (0.6 * tall));
        if (dot(d, d) < 1.0) r = vec3(d, 1); else if (d.y > 0.0 && abs(aside) < thin && r.z == 0.0) r = vec3(aside / thin, 0, 0.6);
    }
    return r;
}
// `outward`: where its surface looks, away from what it is the surface of. What drops do to how it looks there goes into `looks`.
void soak(uint soaks, float glass, bool drawn, vec3 at, vec3 outward, inout vec3 looks, inout vec3 base, inout float metal, inout float rough, inout vec3 glow) {
    const uint w = NET(0);
    if (w == 0u || soaks == 2u) return;
    if (soaks == 4u || glass > 0.0) {
        const float much = soak_word(w, 9u);
        if (!(much > 0.0) || soaks != 4u && soaks != 0u || abs(looks.z) > 0.7) return;
        const vec2 off = outward.xy * 0.5;
        const float there = max(open_at(w, vec3(at.xy + off, at.z)), soaks == 4u ? open_at(w, vec3(at.xy - off, at.z)) : 0.0);
        if (!(there > 0.5)) return;
        const vec3 side = normalize(vec3(-looks.y, looks.x, 0)), d = drops(vec2(dot(at, side), at.z), soak_word(w, 8u), much, drawn);
        if (!(d.z > 0.0)) return;
        if (drawn) { glow *= 1.0 + 0.3 * d.z; base = base * (1.0 - 0.5 * d.z) + vec3(0.8, 0.9, 1.0) * (0.5 * d.z); return; }
        // It shows all upside down: the ground above, and the sky below.
        glow *= 1.0 - d.z * (0.5 * d.y + 0.3 * dot(d.xy, d.xy) + 0.15);
        rough += (0.05 - rough) * d.z;
        looks = normalize(looks + (side * d.x + vec3(0, 0, d.y)) * (0.55 * d.z));
        return;
    }
    const bool snow = soak_word(w, 0u) > 1.5; const float lies = soak_word(w, 1u);
    if (!(lies > 0.0) && soaks != 3u || snow && soaks == 1u) return;
    const float open = open_at(w, vec3(at.xy + looks.xy * 0.25, at.z));
    if (!(open > 0.0)) return;
    if (soaks == 3u) {
        const float grown = open * soak_word(w, 10u);
        if (snow) { const float c = 0.92 * grown * smoothstep(0.15, 0.85, looks.z); base = base * (1.0 - c) + vec3(0.83, 0.86, 0.92) * c; metal *= 1.0 - c; rough += (0.9 - rough) * c; return; }
        const float wet = grown * (0.55 + 0.45 * max(looks.z, 0.0));
        base *= 1.0 - 0.55 * wet * (1.0 - metal); rough += (min(rough, 0.34) - rough) * 0.7 * wet;
        return;
    }
    const float some = spotted(at.xy * 0.7) * 0.65 + spotted(at.xy * 2.6 + vec2(17, 5)) * 0.35;
    if (snow) {
        const float c = open * smoothstep(0.05, 0.3, looks.z) * smoothstep(0.28, 0.5, looks.z * 0.62 + (some - 0.5) * 0.55 + (lies - 0.5) * 0.75);
        base = base * (1.0 - c) + vec3(0.83, 0.86, 0.92) * c; metal *= 1.0 - c; rough += (0.9 - rough) * c;
        return;
    }
    const float wet = open * lies * (0.4 + 0.6 * max(looks.z, 0.0)) * (soaks > 0u ? 0.5 : 1.0);
    base *= 1.0 - 0.42 * wet * (1.0 - metal); rough += (min(rough, 0.24) - rough) * 0.8 * wet;
    if (soaks > 0u) return;
    const float from = 0.86 - 0.4 * lies, pool = open * smoothstep(0.965, 0.985, looks.z) * smoothstep(from, from + 0.05, some);
    base = drawn ? base * (1.0 - 0.6 * pool) + vec3(0.5, 0.58, 0.68) * (0.6 * pool) : base * (1.0 - 0.45 * pool);
    rough += (0.03 - rough) * pool;
}
