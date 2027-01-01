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
        if (float(NET(w + 8u + c / 2u) >> (c % 2u) * 16u & 0xffffu) <= least) sum += (k % 2u == 0u ? 1.0 - t.x : t.x) * (k / 2u == 0u ? 1.0 - t.y : t.y);
    }
    return sum;
}
void soak(uint soaks, float glass, bool drawn, vec3 at, vec3 looks, inout vec3 base, inout float metal, inout float rough) {
    const uint w = NET(0);
    if (w == 0u || soaks > 1u || glass > 0.0) return;
    const bool snow = soak_word(w, 0u) > 1.5;
    if (snow && soaks > 0u) return;
    const float open = open_at(w, vec3(at.xy + looks.xy * 0.25, at.z));
    if (!(open > 0.0)) return;
    const float lies = soak_word(w, 1u), some = spotted(at.xy * 0.7) * 0.65 + spotted(at.xy * 2.6 + vec2(17, 5)) * 0.35;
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
