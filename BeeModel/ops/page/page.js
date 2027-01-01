'use strict';
// Shows the model of this page: a GLB file, as BeeModel writes it. It needs nothing else, and asks nobody for anything.
(() => {
const el = id => document.getElementById(id), view = el('view'), stage = JSON.parse(el('stage').textContent);
const fail = why => { const n = el('no'); n.textContent = why; n.hidden = false; el('top').hidden = !stage.name; el('foot').hidden = true; for (const b of el('tools').children) if (b.id !== 'save') b.hidden = true; };

// ---- numbers. All is as in the file, with Y up; only light is worked out as BeeModel does it, with Z up.
const up = v => [v[0], v[2], -v[1]], dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const plus = (a, b, k = 1) => [a[0] + b[0] * k, a[1] + b[1] * k, a[2] + b[2] * k];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const unit = a => { const l = Math.hypot(...a) || 1; return [a[0] / l, a[1] / l, a[2] / l]; };
const times = (a, b) => { const o = new Float32Array(16); for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) o[c * 4 + r] = a[r] * b[c * 4] + a[r + 4] * b[c * 4 + 1] + a[r + 8] * b[c * 4 + 2] + a[r + 12] * b[c * 4 + 3]; return o; };
const point = (m, x, y, z) => [m[0] * x + m[4] * y + m[8] * z + m[12], m[1] * x + m[5] * y + m[9] * z + m[13], m[2] * x + m[6] * y + m[10] * z + m[14]];
const placed = (t, q, s) => { const [x, y, z, w] = q; return new Float32Array([(1 - 2 * (y * y + z * z)) * s[0], 2 * (x * y + z * w) * s[0], 2 * (x * z - y * w) * s[0], 0, 2 * (x * y - z * w) * s[1], (1 - 2 * (x * x + z * z)) * s[1], 2 * (y * z + x * w) * s[1], 0, 2 * (x * z + y * w) * s[2], 2 * (y * z - x * w) * s[2], (1 - 2 * (x * x + y * y)) * s[2], 0, t[0], t[1], t[2], 1]); };
const look = (eye, right, top, back) => new Float32Array([right[0], top[0], back[0], 0, right[1], top[1], back[1], 0, right[2], top[2], back[2], 0, -dot(right, eye), -dot(top, eye), -dot(back, eye), 1]);

// ---- the file, which is packed (zlib) and written as letters
const bytesOf = id => { const s = atob(el(id).textContent.trim()), o = new Uint8Array(s.length); for (let i = 0; i < s.length; i++) o[i] = s.charCodeAt(i); return o; };
const unpacked = (d, size) => {
    const out = new Uint8Array(size); let at = 2, n = 0, have = 0, bits = 0;
    const take = k => { while (bits < k) { have |= d[at++] << bits; bits += 8; } const v = have & (1 << k) - 1; have >>>= k; bits -= k; return v; };
    // All codes by their next bits: what it is, and how many bits that took.
    const table = l => { const most = Math.max(...l, 1), t = new Uint16Array(1 << most), next = []; let code = 0;
        for (let k = 1; k <= most; k++) { next[k] = code; let c = 0; for (const x of l) if (x === k) c++; code = code + c << 1; }
        for (let i = 0; i < l.length; i++) { const k = l[i]; if (!k) continue; let c = next[k]++, r = 0; for (let b = 0; b < k; b++) { r = r << 1 | c & 1; c >>= 1; } for (; r < t.length; r += 1 << k) t[r] = i << 4 | k; }
        return { t, mask: t.length - 1, most }; };
    const read = c => { while (bits < c.most) { have |= (d[at++] | 0) << bits; bits += 8; } const v = c.t[have & c.mask]; have >>>= v & 15; bits -= v & 15; return v >> 4; };
    const longs = [[], []], ways = [[], []];
    for (let i = 0, b = 3; i < 28; i++) { const e = i < 8 ? 0 : (i >> 2) - 1; longs[0].push(b); longs[1].push(e); b += 1 << e; }
    longs[0].push(258); longs[1].push(0);
    for (let i = 0, b = 1; i < 30; i++) { const e = i < 4 ? 0 : (i >> 1) - 1; ways[0].push(b); ways[1].push(e); b += 1 << e; }
    for (let last = 0; !last;) {
        last = take(1); const kind = take(2);
        if (kind === 0) { at -= bits >> 3; have = bits = 0; const l = d[at] | d[at + 1] << 8; at += 4; out.set(d.subarray(at, at + l), n); at += l; n += l; continue; }
        let a, b;
        if (kind === 1) { a = table([...Array(288)].map((_, i) => i < 144 ? 8 : i < 256 ? 9 : i < 280 ? 7 : 8)); b = table(Array(30).fill(5)); }
        else { const x = take(5) + 257, y = take(5) + 1, z = take(4) + 4, l = Array(19).fill(0), all = [];
            for (let i = 0; i < z; i++) l[[16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15][i]] = take(3);
            const c = table(l);
            while (all.length < x + y) { const v = read(c); if (v < 16) all.push(v); else { const w = v === 16 ? all[all.length - 1] : 0; for (let k = v === 16 ? 3 + take(2) : v === 17 ? 3 + take(3) : 11 + take(7); k--;) all.push(w); } }
            a = table(all.slice(0, x)); b = table(all.slice(x)); }
        for (;;) { const v = read(a); if (v < 256) { out[n++] = v; continue; } if (v === 256) break;
            const l = longs[0][v - 257] + take(longs[1][v - 257]), w = read(b), f = ways[0][w] + take(ways[1][w]);
            for (let k = 0; k < l; k++, n++) out[n] = out[n - f]; }
        if (at > d.length + 4) throw Error('cut off');
    }
    return out;
};

let file = null;
const model = () => file || (file = unpacked(bytesOf('model'), stage.size));
if (stage.name) { el('name').textContent = stage.name; el('name').hidden = false; }
if (stage.save) { el('save').hidden = false; el('save').onclick = () => { const a = document.createElement('a'), u = URL.createObjectURL(new Blob([model()], { type: 'model/gltf-binary' })); a.href = u; a.download = stage.file; document.body.append(a); a.click(); a.remove(); setTimeout(() => URL.revokeObjectURL(u), 60000); }; }

// ---- light, as the 3D view of BeeModel has it
const LIGHT = `#version 300 es
precision highp float; precision highp int; precision highp sampler2D; precision highp sampler2DShadow;
uniform vec4 sun, glare; uniform vec3 air; uniform sampler2D sky;
vec3 z(vec3 v) { return vec3(v.x, -v.z, v.y); }
float lamp(vec3 d, vec3 to, float size, float rough) { float w = mix(0.03, 0.75, rough); return smoothstep(size - w, size + w * 0.3, dot(d, normalize(to))) / (1.0 + 1.5 * rough * rough); }
vec3 studio(vec3 d, float rough) {
    float u = smoothstep(-0.15 - rough, 0.5 + rough, d.z); vec3 c = mix(vec3(0.15, 0.143, 0.135), vec3(0.50, 0.53, 0.58), u);
    float s = 0.5 + 0.5 * sin(atan(d.y, d.x) * 5.0 + 0.6), w = mix(0.04, 0.6, rough);
    c += vec3(0.42, 0.43, 0.45) * mix(smoothstep(0.62 - w, 0.62 + w, s), 0.4, rough * rough) * smoothstep(0.75, 0.1, abs(d.z - 0.05)) * min(1.0, 6.0 * length(d.xy));
    return c + vec3(1.0, 0.96, 0.9) * 3.8 * lamp(d, vec3(-0.55, -0.6, 0.75), 0.93, rough) + vec3(0.8, 0.9, 1.0) * 2.4 * lamp(d, vec3(0.85, -0.15, 0.35), 0.95, rough) + vec3(1.0) * 2.5 * lamp(d, vec3(0.1, 0.9, 0.5), 0.95, rough);
}
vec3 around(vec3 d, float rough) { return sun.w > 0.5 ? textureLod(sky, vec2(0.5 - atan(d.y, d.x) / 6.2831853, acos(clamp(d.z, -1.0, 1.0)) / 3.1415927), rough * 8.0).rgb : studio(d, rough); }
vec3 shown(vec3 c) { return pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2)); }
`;
const SHADE = `
uniform sampler2DShadow dark; uniform mat4 toDark; uniform float texel;
float lit(vec3 p, vec3 n) {
    vec4 q = toDark * vec4(p + n * texel * 1.6, 1); vec3 c = q.xyz * 0.5 + 0.5;
    if (any(lessThan(c, vec3(0))) || any(greaterThan(c, vec3(1)))) return 1.0;
    float s = 0.0; vec2 e = 1.0 / vec2(textureSize(dark, 0));
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) s += texture(dark, vec3(c.xy + vec2(x, y) * e, c.z - 0.0004));
    vec2 f = smoothstep(vec2(0), vec2(0.06), min(c.xy, 1.0 - c.xy));
    return mix(1.0, s / 9.0, f.x * f.y);
}`;
const BENT = `uniform highp sampler2D bones; uniform int skin;
mat4 bone(uint j) { int i = (skin + int(j)) * 4; ivec2 p = ivec2(i & 1023, i >> 10); return mat4(texelFetch(bones, p, 0), texelFetch(bones, p + ivec2(1, 0), 0), texelFetch(bones, p + ivec2(2, 0), 0), texelFetch(bones, p + ivec2(3, 0), 0)); }
mat4 whole() { return skin < 0 ? place : bone(joint.x) * much.x + bone(joint.y) * much.y + bone(joint.z) * much.z + bone(joint.w) * much.w; }`;
const SOURCES = {
    thing: [`#version 300 es
precision highp float; precision highp int;
layout(location=0) in vec3 at; layout(location=1) in vec3 normal; layout(location=2) in vec2 uv; layout(location=3) in uvec4 joint; layout(location=4) in vec4 much;
uniform mat4 eye, place; ${BENT}
out vec3 p, n; out vec2 t;
void main() { mat4 m = whole(); vec4 w = m * vec4(at, 1); p = w.xyz; mat3 k = mat3(m);
    n = mat3(cross(k[1], k[2]), cross(k[2], k[0]), cross(k[0], k[1])) * normal * sign(dot(k[0], cross(k[1], k[2]))); t = uv; gl_Position = eye * w; }`,
    LIGHT + SHADE + `
in vec3 p, n; in vec2 t;
uniform vec3 from; uniform vec4 base, toon; uniform vec3 glow; uniform vec4 stuff; uniform sampler2D cover; uniform bool covered; uniform int id, pass;
layout(location=0) out vec4 o; layout(location=1) out vec4 what; layout(location=2) out vec4 lies;
vec2 oct(vec3 v) { v /= abs(v.x) + abs(v.y) + abs(v.z); vec2 e = v.z >= 0.0 ? v.xy : (1.0 - abs(v.yx)) * vec2(v.x >= 0.0 ? 1.0 : -1.0, v.y >= 0.0 ? 1.0 : -1.0); return e * 0.5 + 0.5; }
void main() {
    vec3 color = base.rgb; float alpha = base.a;
    if (covered) { vec4 c = texture(cover, t); if (c.a < 0.5) discard; color *= c.rgb; }
    vec3 view = normalize(from - p), flat_ = cross(dFdx(p), dFdy(p)); flat_ = dot(flat_, flat_) > 0.0 ? normalize(flat_) : view; if (dot(flat_, view) < 0.0) flat_ = -flat_;
    vec3 m = dot(n, n) > 0.0 ? normalize(n) : flat_; if (dot(m, flat_) < 0.0) m = -m;
    float c0 = dot(m, view); if (c0 < 0.01) m = normalize(m + view * (0.01 - c0));
    what = vec4(float(id & 255) / 255.0, float(id >> 8) / 255.0, oct(m)); lies = vec4(oct(flat_), 0, 1);
    if (pass == 2) { o = vec4(0); return; }
    float there = lit(p, flat_);
    vec3 a = z(m), v = z(view);
    const vec3 K = vec3(-0.5531, -0.6034, 0.7543);
    if (toon.x > 0.0) {
        vec3 tint = vec3(1); float part;
        if (sun.w > 0.5) {
            vec3 heaven = air * 3.1415927, whole = heaven + glare.rgb, some = heaven * (0.5 + 0.5 * a.z) + glare.rgb * max(dot(a, sun.xyz), 0.0) * there, hue = whole * 0.3 + some;
            const vec3 to = vec3(0.2126, 0.7152, 0.0722); part = dot(some, to) / max(dot(whole, to), 1e-6);
            tint = hue / max(max(hue.r, max(hue.g, hue.b)), 1e-6) * min(max(whole.r, max(whole.g, whole.b)) / 3.1415927, 1.0);
        } else part = 0.3 * (0.5 + 0.5 * a.z) + max(dot(a, K), 0.0) * there + 0.29 * max(dot(a, normalize(vec3(0.85, -0.15, 0.35))), 0.0) + 0.23 * max(dot(a, normalize(vec3(0.1, 0.9, 0.5))), 0.0);
        float along = pow(clamp(part, 0.0, 1.0), 0.6666667) * toon.x, next = round(along);
        float k = min(next - 1.0 + clamp((along - next) / max(fwidth(along), 1e-6) + 0.5, 0.0, 1.0), toon.x - 1.0);
        o = vec4(shown(color * (toon.y + (1.0 - toon.y) * max(k, 0.0) / (toon.x - 1.0)) * tint + glow), alpha); o.rgb *= pass == 1 ? alpha : 1.0; if (pass == 0) o.a = 1.0; return;
    }
    float metal = stuff.x, rough = clamp(stuff.y, 0.02, 1.0), glass = stuff.z * (1.0 - metal), facing = max(dot(a, v), 1e-3);
    vec3 light = mix(vec3(0.17, 0.165, 0.16), vec3(0.46, 0.48, 0.52), 0.5 + 0.5 * a.z) + vec3(1.0, 0.96, 0.9) * 0.62 * max(dot(a, K), 0.0) * there
        + vec3(0.8, 0.9, 1.0) * 0.18 * max(dot(a, normalize(vec3(0.85, -0.15, 0.35))), 0.0) + 0.14 * max(dot(a, normalize(vec3(0.1, 0.9, 0.5))), 0.0);
    if (sun.w > 0.5) light = air * (0.85 + 0.35 * a.z) + glare.rgb * max(dot(a, sun.xyz), 0.0) * 0.26 * there;
    vec4 r = rough * vec4(-1, -0.0275, -0.572, 0.022) + vec4(1, 0.0425, 1.04, -0.04);
    float e = min(r.x * r.x, exp2(-9.28 * facing)) * r.x + r.y; vec2 ab = vec2(-1.04, 1.04) * e + r.zw;
    vec3 f0 = mix(vec3(0.04), color, metal), spec = (f0 * ab.x + ab.y) * (1.0 + f0 * (1.0 / (ab.x + ab.y) - 1.0));
    alpha *= 1.0 - 0.85 * glass;
    vec3 c = color * (1.0 - metal) * light * (pass == 1 ? alpha : 1.0) + around(reflect(-v, a), rough) * spec * (0.55 + 0.45 * there);
    if (stuff.w > 0.0) c += around(reflect(-v, a), 0.05) * (0.04 + 0.96 * pow(1.0 - facing, 5.0)) * stuff.w;
    c += glow;
    c = mix(c, 1.0 - 0.36 / (c + 0.2), step(0.4, c));
    // What is mirrored in something clear is there as much as it is bright.
    float full = pass == 1 ? clamp(max(alpha, max(c.r, max(c.g, c.b))), 0.02, 1.0) : 1.0;
    o = vec4(shown(max(c, 0.0) / full) * full, full);
}`],
    shade: [`#version 300 es
precision highp float; precision highp int;
layout(location=0) in vec3 at; layout(location=2) in vec2 uv; layout(location=3) in uvec4 joint; layout(location=4) in vec4 much;
uniform mat4 eye, place; ${BENT}
out vec2 t; void main() { t = uv; gl_Position = eye * whole() * vec4(at, 1); }`, `#version 300 es
precision highp float; in vec2 t; uniform sampler2D cover; uniform bool covered; void main() { if (covered && texture(cover, t).a < 0.5) discard; }`],
    sky: [`#version 300 es
precision highp float; uniform mat4 back; out vec3 d; void main() { vec2 c = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 4.0 - 1.0; vec4 a = back * vec4(c, 1, 1), b = back * vec4(c, -1, 1); d = a.xyz / a.w - b.xyz / b.w; gl_Position = vec4(c, 1, 1); }`,
    LIGHT + `in vec3 d; layout(location=0) out vec4 o; layout(location=1) out vec4 what; layout(location=2) out vec4 lies;
void main() { vec3 v = z(normalize(d)); what = vec4(0); lies = vec4(0);
    o = vec4(sun.w > 0.5 ? shown(around(v, 0.0)) : mix(vec3(0.80, 0.775, 0.735), vec3(0.955, 0.945, 0.925), smoothstep(-0.55, 0.45, v.z)), 1); }`],
    floor: [`#version 300 es
precision highp float; uniform mat4 eye; uniform vec4 disc; out vec3 p; void main() { vec2 c = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 2.0 - 1.0; p = vec3(disc.x + c.x * disc.w, disc.y, disc.z + c.y * disc.w); gl_Position = eye * vec4(p, 1); }`,
    LIGHT + SHADE + `uniform vec4 disc; in vec3 p; layout(location=0) out vec4 o;
void main() { float far = length(p.xz - disc.xz) / disc.w; o = vec4(0, 0, 0, (1.0 - lit(p, vec3(0, 1, 0))) * 0.34 * smoothstep(1.0, 0.5, far)); }`],
    // Lines of ink, where ink.frag of BeeModel has them: on what is nearer, where something else begins or where it bends. And one around what was tapped.
    ink: [`#version 300 es
void main() { gl_Position = vec4(vec2(gl_VertexID & 1, gl_VertexID >> 1) * 4.0 - 1.0, 0, 1); }`, `#version 300 es
precision highp float; precision highp int; precision highp sampler2D;
uniform sampler2D color, what, lies, depth, inks; uniform mat4 back; uniform vec3 from; uniform ivec2 chosen; uniform vec2 size; uniform float line; uniform bool inky; out vec4 o;
struct Dot { int id; vec3 at, looks, flat_; float ink; };
vec3 unoct(vec2 e) { e = e * 2.0 - 1.0; vec3 v = vec3(e, 1.0 - abs(e.x) - abs(e.y)); float k = max(-v.z, 0.0); v.x += v.x >= 0.0 ? -k : k; v.y += v.y >= 0.0 ? -k : k; return normalize(v); }
int idAt(ivec2 p) { vec2 w = texelFetch(what, p, 0).xy; return int(w.x * 255.0 + 0.5) + int(w.y * 255.0 + 0.5) * 256; }
vec3 place(vec2 p, float d) { vec4 q = back * vec4(vec3((p + 0.5) / size, d) * 2.0 - 1.0, 1); return q.xyz / q.w; }
vec4 inkOf(int id, int k) { return texelFetch(inks, ivec2((id & 511) * 2 + k, id >> 9), 0); }
Dot dotAt(ivec2 p) { Dot d; d.id = idAt(p); d.ink = 0.0; d.at = d.looks = d.flat_ = vec3(0); if (d.id == 0) return d; d.at = place(vec2(p), texelFetch(depth, p, 0).r); d.looks = unoct(texelFetch(what, p, 0).zw); d.flat_ = unoct(texelFetch(lies, p, 0).xy); d.ink = inkOf(d.id, 0).w; return d; }
bool ends(Dot a, Dot b, float wide) {
    if (b.id == 0) return true;
    vec3 d = b.at - a.at, view = normalize(from - a.at);
    if (max(abs(dot(d, a.flat_)), abs(dot(d, b.flat_))) > wide * 3.0) return dot(d, view) < 0.0;
    if (a.id != b.id) return !(b.ink > 0.0) || a.id < b.id;
    if (dot(a.looks, b.looks) < 0.5) { float x = dot(a.looks, view), y = dot(b.looks, view); return x > y || (x == y && a.looks.y >= b.looks.y); }
    return false;
}
void main() {
    ivec2 p = ivec2(gl_FragCoord.xy), most = ivec2(size) - 1; o = vec4(texelFetch(color, p, 0).rgb, 1);
    if (inky) { Dot a = dotAt(p);
        if (a.ink > 0.0) {
            float each = length(place(vec2(p) + vec2(1, 0), texelFetch(depth, p, 0).r) - a.at), r = min(a.ink * size.y / 1080.0 * min(1.0, size.x / size.y / 1.25), inkOf(a.id, 1).x / max(each, 1e-20));
            float much = min(r, 1.0), wide = each * max(r, 1.0); r = max(r, 1.0); bool is = false;
            for (int i = 0; i < 24 && !is; i++) { float w = float(i) * (i < 16 ? 0.3926991 : 0.7853982); ivec2 q = p + ivec2(round(vec2(cos(w), sin(w)) * (i < 16 ? r : r * 0.5)));
                if (any(lessThan(q, ivec2(0))) || any(greaterThan(q, most)) || q == p) continue; is = ends(a, dotAt(q), wide); }
            if (is) o.rgb = mix(o.rgb, inkOf(a.id, 0).rgb, much);
        } }
    if (chosen.y > 0) { int i = idAt(p); if (i < chosen.x || i > chosen.y) for (int k = 0; k < 12; k++) { float w = float(k) * 0.5235988; ivec2 q = clamp(p + ivec2(round(vec2(cos(w), sin(w)) * line)), ivec2(0), most); int j = idAt(q); if (j >= chosen.x && j <= chosen.y) { o.rgb = vec3(1.0, 0.71, 0.13); break; } } }
}`],
    out: [`#version 300 es
out vec2 t; void main() { t = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 2.0; gl_Position = vec4(t * 2.0 - 1.0, 0, 1); }`, `#version 300 es
precision highp float; in vec2 t; uniform sampler2D color; out vec4 o; void main() { o = vec4(texture(color, t).rgb, 1); }`],
};

const start = () => {
    const gl = view.getContext('webgl2', { antialias: false, alpha: false, depth: false, powerPreference: 'high-performance' });
    if (!gl) return fail('This browser can\'t show 3D here. Another one, or a newer one, can.');
    let d; try { d = model(); } catch (e) { return fail('This page isn\'t whole: part of the model is missing.'); }
    const head = new DataView(d.buffer), long = head.getUint32(12, true), g = JSON.parse(new TextDecoder().decode(d.subarray(20, 20 + long))), bin = 28 + long;
    const SIZES = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4, MAT4: 16 };
    const numbers = i => { const a = g.accessors[i], v = g.bufferViews[a.bufferView], T = { 5126: Float32Array, 5125: Uint32Array, 5123: Uint16Array }[a.componentType]; return new T(d.buffer.slice(bin + (v.byteOffset || 0), bin + (v.byteOffset || 0) + a.count * SIZES[a.type] * T.BYTES_PER_ELEMENT)); };

    // ---- programs and textures
    const programs = {}; let drawing = null;
    for (const name in SOURCES) { const p = gl.createProgram(); SOURCES[name].forEach((s, i) => { const h = gl.createShader(i ? gl.FRAGMENT_SHADER : gl.VERTEX_SHADER); gl.shaderSource(h, s); gl.compileShader(h); gl.attachShader(p, h); }); gl.linkProgram(p); programs[name] = { p, at: {} }; }
    for (const name in programs) { const { p, at } = programs[name]; if (!gl.getProgramParameter(p, gl.LINK_STATUS)) { if (gl.isContextLost()) return; console.error(name, gl.getProgramInfoLog(p), ...gl.getAttachedShaders(p).map(h => gl.getShaderInfoLog(h))); return fail('This browser can\'t show the model.'); } for (let i = gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS); i--;) { const n = gl.getActiveUniform(p, i).name; at[n] = gl.getUniformLocation(p, n); } }
    const use = name => { drawing = programs[name].at; gl.useProgram(programs[name].p); };
    const f1 = (n, v) => gl.uniform1f(drawing[n], v), i1 = (n, v) => gl.uniform1i(drawing[n], v), f3 = (n, v) => gl.uniform3fv(drawing[n], v), f4 = (n, v) => gl.uniform4fv(drawing[n], v), m4 = (n, v) => gl.uniformMatrix4fv(drawing[n], false, v);
    const plain = (...how) => { const t = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, t); [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER, gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T].forEach((k, i) => gl.texParameteri(gl.TEXTURE_2D, k, how[i])); return t; };
    const near = () => plain(gl.NEAREST, gl.NEAREST, gl.CLAMP_TO_EDGE, gl.CLAMP_TO_EDGE), bind = (unit, t) => { gl.activeTexture(gl.TEXTURE0 + unit); gl.bindTexture(gl.TEXTURE_2D, t); };
    // COVER 0, SKY 1, DARK 2, BONES 3
    const pictured = (src, upright) => { const t = plain(gl.LINEAR_MIPMAP_LINEAR, gl.LINEAR, gl.REPEAT, upright ? gl.CLAMP_TO_EDGE : gl.REPEAT); gl.texImage2D(gl.TEXTURE_2D, 0, gl.SRGB8_ALPHA8, 1, 1, 0, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array([200, 200, 200, 255])); gl.generateMipmap(gl.TEXTURE_2D); if (!src) return t;
        const i = new Image(); i.onload = () => { const most = Math.min(gl.getParameter(gl.MAX_TEXTURE_SIZE), 4096); let from = i;
            if (Math.max(i.width, i.height) > most) { const k = most / Math.max(i.width, i.height); from = document.createElement('canvas'); from.width = i.width * k; from.height = i.height * k; from.getContext('2d').drawImage(i, 0, 0, from.width, from.height); }
            bind(0, t); gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false); gl.texImage2D(gl.TEXTURE_2D, 0, gl.SRGB8_ALPHA8, gl.RGBA, gl.UNSIGNED_BYTE, from); gl.generateMipmap(gl.TEXTURE_2D); if (src.startsWith('blob:')) URL.revokeObjectURL(src); again(); }; i.src = src; return t; };
    const pictures = (g.images || []).map(i => { const v = g.bufferViews[i.bufferView]; return pictured(URL.createObjectURL(new Blob([d.subarray(bin + (v.byteOffset || 0), bin + (v.byteOffset || 0) + v.byteLength)], { type: i.mimeType }))); });
    const none = pictured(''), sky = stage.sky ? pictured(stage.sky.picture, true) : none;
    const bones = near(), inks = near();

    gl.vertexAttribI4ui(3, 0, 0, 0, 0); // what has no bones says so in whole numbers too
    // ---- what there is
    const looks = (g.materials || []).map(m => { const p = m.pbrMetallicRoughness, x = m.extensions || {}, t = m.extras && m.extras.bee_toon, e = m.emissiveFactor || [0, 0, 0], k = (x.KHR_materials_emissive_strength || {}).emissiveStrength || 1;
        const l = { base: p.baseColorFactor, glow: e.map(v => v * k), cover: p.baseColorTexture ? pictures[g.textures[p.baseColorTexture.index].source] : null, toon: t ? [t[0], t[1], 0, 0] : [0, 0, 0, 0], ink: t ? t.slice(2) : [0, 0, 0, 0] };
        l.stuff = [p.metallicFactor, p.roughnessFactor, (x.KHR_materials_transmission || {}).transmissionFactor || 0, (x.KHR_materials_clearcoat || {}).clearcoatFactor || 0]; l.clear = l.base[3] < 1 || l.stuff[2] > 0; return l; });
    const buffers = new Map(), buffer = (i, kind) => { if (!buffers.has(i)) { const b = gl.createBuffer(); gl.bindBuffer(kind, b); gl.bufferData(kind, numbers(i), gl.STATIC_DRAW); buffers.set(i, b); } return buffers.get(i); };
    const laid = new Map(); // what several things share is there once
    const lay = (p, own) => { const a = p.attributes, key = own || [a.POSITION, a.TEXCOORD_0, a.JOINTS_0, p.indices].join(); if (laid.has(key)) return laid.get(key);
        const v = gl.createVertexArray(); gl.bindVertexArray(v); const shape = { v, n: g.accessors[p.indices].count, places: null, normals: null };
        const put = (at, b, n, whole) => { gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.enableVertexAttribArray(at); if (whole) gl.vertexAttribIPointer(at, n, gl.UNSIGNED_SHORT, 0, 0); else gl.vertexAttribPointer(at, n, gl.FLOAT, false, 0, 0); };
        if (own) { const fresh = i => { const b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.bufferData(gl.ARRAY_BUFFER, numbers(i), gl.DYNAMIC_DRAW); return b; }; shape.places = fresh(a.POSITION); shape.normals = fresh(a.NORMAL); }
        put(0, shape.places || buffer(a.POSITION, gl.ARRAY_BUFFER), 3); put(1, shape.normals || buffer(a.NORMAL, gl.ARRAY_BUFFER), 3);
        if (a.TEXCOORD_0 !== undefined) put(2, buffer(a.TEXCOORD_0, gl.ARRAY_BUFFER), 2);
        if (a.JOINTS_0 !== undefined) { put(3, buffer(a.JOINTS_0, gl.ARRAY_BUFFER), 4, true); put(4, buffer(a.WEIGHTS_0, gl.ARRAY_BUFFER), 4); }
        gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, buffer(p.indices, gl.ELEMENT_ARRAY_BUFFER)); gl.bindVertexArray(null); laid.set(key, shape); return shape; };
    const nodes = g.nodes.map((n, i) => ({ i, name: n.name || '', t: n.translation || [0, 0, 0], q: n.rotation || [0, 0, 0, 1], s: n.scale || [1, 1, 1], m: null, up: -1, skin: n.skin, mesh: n.mesh, draws: [0, -1], weights: null }));
    g.nodes.forEach((n, i) => (n.children || []).forEach(c => nodes[c].up = i));
    const rest = nodes.map(n => ({ t: n.t, q: n.q, s: n.s, weights: n.mesh === undefined ? null : g.meshes[n.mesh].weights || null }));
    const order = []; { const go = i => { order.push(nodes[i]); (g.nodes[i].children || []).forEach(go); }; g.scenes[0].nodes.forEach(go); }
    const skins = (g.skins || []).map(k => ({ joints: k.joints, back: numbers(k.inverseBindMatrices), from: 0 })); let held = 0; for (const k of skins) { k.from = held; held += k.joints.length; }
    const boneRows = new Float32Array(Math.ceil(Math.max(held, 1) / 256) * 4096);
    const draws = [], changing = [];
    const boxes = new Map();
    for (const n of order) { if (n.mesh === undefined) continue; const mesh = g.meshes[n.mesh]; n.draws[0] = draws.length + 1; const low = [1 / 0, 1 / 0, 1 / 0], high = [-1 / 0, -1 / 0, -1 / 0];
        for (const p of mesh.primitives) { const a = g.accessors[p.attributes.POSITION]; for (let k = 0; k < 3; k++) { low[k] = Math.min(low[k], a.min[k]); high[k] = Math.max(high[k], a.max[k]); }
            const own = p.targets ? 'own ' + n.i + ' ' + draws.length : null, shape = lay(p, own); draws.push({ n, shape, look: looks[p.material], fine: 0 });
            if (own) changing.push({ n, shape, at: numbers(p.attributes.POSITION), normal: numbers(p.attributes.NORMAL), to: p.targets.map(t => [numbers(t.POSITION), numbers(t.NORMAL)]), last: null }); }
        n.low = low; n.high = high; n.draws[1] = draws.length; }
    const clear = draws.filter(x => x.look.clear), solid = draws.filter(x => !x.look.clear);
    const inked = draws.some(x => x.look.ink[0] > 0);

    // ---- movement
    const moves = (g.animations || []).map(a => { const s = a.samplers.map(x => ({ times: numbers(x.input), to: numbers(x.output) })); let low = 1 / 0, high = 0; for (const x of s) { low = Math.min(low, x.times[0]); high = Math.max(high, x.times[x.times.length - 1]); } return { name: a.name, low, high, channels: a.channels.map(c => ({ n: nodes[c.target.node], path: c.target.path, s: s[c.sampler] })) }; });
    let move = moves.length ? 0 : -1, now = 0, plays = false;
    const pose = t => {
        nodes.forEach((n, i) => { n.t = rest[i].t; n.q = rest[i].q; n.s = rest[i].s; n.weights = rest[i].weights; });
        if (move >= 0) for (const c of moves[move].channels) { const { times: a, to } = c.s, each = to.length / a.length; let lo = 0, hi = a.length - 1; while (hi - lo > 1) { const k = lo + hi >> 1; if (a[k] <= t) lo = k; else hi = k; }
            const k = Math.min(Math.max((t - a[lo]) / (a[hi] - a[lo] || 1), 0), 1), v = new Array(each); let side = 1;
            if (c.path === 'rotation') { let s = 0; for (let j = 0; j < 4; j++) s += to[lo * 4 + j] * to[hi * 4 + j]; if (s < 0) side = -1; }
            let sum = 0; for (let j = 0; j < each; j++) { v[j] = to[lo * each + j] * (1 - k) + to[hi * each + j] * k * side; sum += v[j] * v[j]; }
            if (c.path === 'rotation') { sum = Math.sqrt(sum) || 1; for (let j = 0; j < 4; j++) v[j] /= sum; c.n.q = v; } else if (c.path === 'translation') c.n.t = v; else if (c.path === 'scale') c.n.s = v; else c.n.weights = v; }
        for (const n of order) { const own = placed(n.t, n.q, n.s); n.m = n.up < 0 ? own : times(nodes[n.up].m, own); }
        for (const k of skins) k.joints.forEach((j, i) => boneRows.set(times(nodes[j].m, k.back.subarray(i * 16, i * 16 + 16)), (k.from + i) * 16));
        if (held) { bind(3, bones); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA32F, 1024, boneRows.length / 4096, 0, gl.RGBA, gl.FLOAT, boneRows); }
        for (const c of changing) { const w = c.n.weights || [], key = w.join(); if (key === c.last) continue; c.last = key; const a = c.at.slice(), b = c.normal.slice();
            w.forEach((k, i) => { if (Math.abs(k) < 1e-4 || !c.to[i]) return; const [x, y] = c.to[i]; for (let j = 0; j < a.length; j++) { a[j] += x[j] * k; b[j] += y[j] * k; } });
            gl.bindBuffer(gl.ARRAY_BUFFER, c.shape.places); gl.bufferSubData(gl.ARRAY_BUFFER, 0, a); gl.bindBuffer(gl.ARRAY_BUFFER, c.shape.normals); gl.bufferSubData(gl.ARRAY_BUFFER, 0, b); }
    };
    // How far something reaches where it is now. What bones bend is gone through point by point.
    const reach = n => { const low = [1 / 0, 1 / 0, 1 / 0], high = [-1 / 0, -1 / 0, -1 / 0], add = p => { for (let k = 0; k < 3; k++) { low[k] = Math.min(low[k], p[k]); high[k] = Math.max(high[k], p[k]); } };
        if (n.skin === undefined) { for (let i = 0; i < 8; i++) add(point(n.m, i & 1 ? n.high[0] : n.low[0], i & 2 ? n.high[1] : n.low[1], i & 4 ? n.high[2] : n.low[2])); return [low, high]; }
        for (const p of g.meshes[n.mesh].primitives) { const a = numbers(p.attributes.POSITION), j = numbers(p.attributes.JOINTS_0), w = numbers(p.attributes.WEIGHTS_0), from = skins[n.skin].from, step = Math.max(1, Math.floor(a.length / 3 / 4000));
            for (let i = 0; i < a.length / 3; i += step) { const q = [0, 0, 0]; for (let k = 0; k < 4; k++) { const s = w[i * 4 + k]; if (!s) continue; const o = (from + j[i * 4 + k]) * 16, x = point(boneRows.subarray(o, o + 16), a[i * 3], a[i * 3 + 1], a[i * 3 + 2]); for (let c = 0; c < 3; c++) q[c] += x[c] * s; } add(q); } }
        return [low, high]; };
    now = move < 0 ? 0 : Math.min(Math.max(stage.now, moves[move].low), moves[move].high); pose(now);
    const all = [[1 / 0, 1 / 0, 1 / 0], [-1 / 0, -1 / 0, -1 / 0]], parts = [];
    for (const n of order) if (n.mesh !== undefined) { const r = reach(n); parts.push(r); for (let k = 0; k < 3; k++) { all[0][k] = Math.min(all[0][k], r[0][k]); all[1][k] = Math.max(all[1][k], r[1][k]); } }
    const middle = plus(all[0], all[1]).map(v => v / 2), wide = Math.max(Math.hypot(...plus(all[1], all[0], -1)) / 2, 1e-4), span = plus(all[1], all[0], -1);
    // It stands on a floor of its own, or else it gets one that shows only its shadow.
    const grounded = parts.some(r => r[1][0] - r[0][0] > span[0] * 0.7 && r[1][2] - r[0][2] > span[2] * 0.7 && r[0][1] < all[0][1] + span[1] * 0.3 && (r[1][1] - r[0][1] < span[1] * 0.35 || span[1] < 0.2 * Math.hypot(span[0], span[2])));
    // How broad a line on something may be at most, as Scene.broadest_line has it.
    { const rows = Math.ceil((draws.length + 1) / 512), l = new Float32Array(rows * 4096); draws.forEach((x, i) => { const n = x.n, s = [0, 1, 2].map(k => (n.high[k] - n.low[k]) * (n.skin === undefined ? Math.hypot(n.m[k * 4], n.m[k * 4 + 1], n.m[k * 4 + 2]) : 1)).sort((a, b) => a - b); l.set([x.look.ink[1], x.look.ink[2], x.look.ink[3], x.look.ink[0], s[1] * 0.08], (i + 1) * 8); }); bind(0, inks); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA32F, 1024, rows, 0, gl.RGBA, gl.FLOAT, l); }

    // ---- the camera: about what it turns, how far from that, and the way, in degrees
    const DEG = Math.PI / 180, first = { at: up(stage.eye.at), far: stage.eye.far, yaw: stage.eye.yaw, pitch: stage.eye.pitch }, fov = Math.min(Math.max(stage.eye.fov, 5), 100) * DEG;
    const whole = () => { const a = Math.atan(Math.tan(fov / 2)); first.at = middle; first.far = wide * 1.12 / Math.sin(a); };
    const axes = c => { const y = c.yaw * DEG, p = c.pitch * DEG, sy = Math.sin(y), cy = Math.cos(y), sp = Math.sin(p), cp = Math.cos(p); return { right: up([-sy, cy, 0]), top: up([-sp * cy, -sp * sy, cp]), back: up([cp * cy, cp * sy, sp]) }; };
    // Or else it would be a dot in a wide room.
    const tiny = wide / (stage.eye.far * Math.tan(fov / 2)) < 0.4;
    if (stage.fit || tiny) whole(); else { const a = axes(first), eye = plus(first.at, a.back, first.far), t = Math.tan(fov / 2); // or nothing of it would be seen
        if (!parts.some(r => { const q = plus(plus(r[0], r[1]).map(v => v / 2), eye, -1), z = -dot(q, a.back), s = Math.hypot(...plus(r[1], r[0], -1)) / 2; return z > 0 && Math.abs(dot(q, a.right)) < z * t * 1.8 + s && Math.abs(dot(q, a.top)) < z * t + s && s / z > 0.01; })) whole(); }
    let cam = { ...first }, goal = null, seen = null;
    const aspect = () => Math.max(view.clientWidth, 1) / Math.max(view.clientHeight, 1);
    // On an upright screen it stands further back, so that as much is seen from side to side.
    const far = () => cam.far * Math.max(1, 1.25 / aspect());
    const looking = () => { const a = axes(cam), dist = far(), eye = plus(cam.at, a.back, dist), v = look(eye, a.right, a.top, a.back), to = Math.hypot(...plus(eye, middle, -1)) + wide * 2.5, n = Math.max(Math.min(dist * 0.02, wide), to * 2e-5), t = Math.tan(fov / 2), f = to * 1.05;
        const p = new Float32Array([1 / (t * aspect()), 0, 0, 0, 0, 1 / t, 0, 0, 0, 0, -(f + n) / (f - n), -1, 0, 0, -2 * f * n / (f - n), 0]); const k = -(f + n) / (f - n), l = -2 * f * n / (f - n);
        const pb = new Float32Array([t * aspect(), 0, 0, 0, 0, t, 0, 0, 0, 0, 0, 1 / l, 0, 0, -1, k / l]), vb = new Float32Array([...a.right, 0, ...a.top, 0, ...a.back, 0, ...eye, 1]);
        return seen = { eye, a, dist, m: times(p, v), back: times(vb, pb) }; };

    // ---- drawing
    const DARK = Math.min(2048, gl.getParameter(gl.MAX_TEXTURE_SIZE)), dark = plain(gl.LINEAR, gl.LINEAR, gl.CLAMP_TO_EDGE, gl.CLAMP_TO_EDGE); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_COMPARE_MODE, gl.COMPARE_REF_TO_TEXTURE); gl.texStorage2D(gl.TEXTURE_2D, 1, gl.DEPTH_COMPONENT24, DARK, DARK);
    const shadows = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, shadows); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.TEXTURE_2D, dark, 0); gl.drawBuffers([gl.NONE]); gl.readBuffer(gl.NONE);
    const room = gl.createFramebuffer(), page = gl.createFramebuffer(); let t = null, W = 0, H = 0;
    const sized = (w, h) => { if (w === W && h === H) return; W = w; H = h; if (t) for (const k in t) gl.deleteTexture(t[k]); t = { color: near(), what: near(), lies: near(), depth: near(), done: plain(gl.LINEAR, gl.LINEAR, gl.CLAMP_TO_EDGE, gl.CLAMP_TO_EDGE) };
        for (const k in t) { bind(0, t[k]); gl.texStorage2D(gl.TEXTURE_2D, 1, k === 'depth' ? gl.DEPTH_COMPONENT24 : gl.RGBA8, W, H); }
        gl.bindFramebuffer(gl.FRAMEBUFFER, room); ['color', 'what', 'lies'].forEach((k, i) => gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0 + i, gl.TEXTURE_2D, t[k], 0)); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.TEXTURE_2D, t.depth, 0);
        gl.bindFramebuffer(gl.FRAMEBUFFER, page); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t.done, 0); };
    const sun = stage.sky ? unit(up(stage.sky.sun)) : unit(up([-0.55, -0.6, 0.75]));
    const thing = (x, i, shading) => { if (drawing.place) m4('place', x.n.m); i1('skin', x.n.skin === undefined ? -1 : skins[x.n.skin].from); bind(0, x.look.cover || none); i1('covered', x.look.cover ? 1 : 0);
        if (shading) { i1('id', i); f4('base', x.look.base); f4('toon', x.look.toon); f3('glow', x.look.glow); f4('stuff', x.look.stuff); } gl.bindVertexArray(x.shape.v); gl.drawElements(gl.TRIANGLES, x.shape.n, gl.UNSIGNED_INT, 0); };
    draws.forEach((x, i) => x.id = i + 1);
    const light = () => { const s = stage.sky; f4('sun', s ? [...s.sun, 1] : [0, 0, 0, 0]); f4('glare', s ? [...s.glare, 0] : [0, 0, 0, 0]); f3('air', s ? s.air : [0, 0, 0]); i1('sky', 1); bind(1, sky); };
    let toDark = null, texel = 0;
    const shade = () => { const r = Math.min(wide * 1.25, Math.max(seen.dist * 1.6, wide * 0.05)), at = r < wide * 1.25 ? cam.at : middle, side = unit(Math.abs(sun[1]) > 0.99 ? cross([0, 0, 1], sun) : cross([0, 1, 0], sun)), top = cross(sun, side); texel = 2 * r / DARK;
        const x = Math.round(dot(at, side) / texel) * texel, y = Math.round(dot(at, top) / texel) * texel, deep = wide * 2.6, z0 = dot(middle, sun); // in whole dots, so that edges stay as the camera goes
        toDark = new Float32Array([side[0] / r, top[0] / r, -sun[0] / deep, 0, side[1] / r, top[1] / r, -sun[1] / deep, 0, side[2] / r, top[2] / r, -sun[2] / deep, 0, -x / r, -y / r, z0 / deep, 1]);
        gl.bindFramebuffer(gl.FRAMEBUFFER, shadows); gl.viewport(0, 0, DARK, DARK); gl.clear(gl.DEPTH_BUFFER_BIT); gl.enable(gl.POLYGON_OFFSET_FILL); gl.polygonOffset(1.5, 2); use('shade'); m4('eye', toDark); i1('cover', 0); i1('bones', 3); bind(3, bones); for (const x of solid) thing(x, x.id, false); gl.disable(gl.POLYGON_OFFSET_FILL); };
    const things = (list, pass) => { use('thing'); light(); m4('eye', seen.m); f3('from', seen.eye); m4('toDark', toDark); f1('texel', texel); i1('cover', 0); i1('dark', 2); bind(2, dark); i1('bones', 3); bind(3, bones); i1('pass', pass); for (const x of list) thing(x, x.id, true); };
    let chosen = null;
    const draw = k => {
        const w = Math.max(1, Math.round(view.clientWidth * devicePixelRatio)), h = Math.max(1, Math.round(view.clientHeight * devicePixelRatio)); if (view.width !== w || view.height !== h) { view.width = w; view.height = h; }
        const most = gl.getParameter(gl.MAX_TEXTURE_SIZE); k = Math.min(k, Math.sqrt(9e6 / (w * h)), most / w, most / h); sized(Math.max(1, Math.round(w * k)), Math.max(1, Math.round(h * k)));
        looking(); gl.enable(gl.DEPTH_TEST); gl.depthMask(true); gl.disable(gl.BLEND); shade();
        gl.bindFramebuffer(gl.FRAMEBUFFER, room); gl.viewport(0, 0, W, H); gl.drawBuffers([gl.COLOR_ATTACHMENT0, gl.COLOR_ATTACHMENT1, gl.COLOR_ATTACHMENT2]); gl.clear(gl.DEPTH_BUFFER_BIT);
        gl.bindVertexArray(null); gl.disable(gl.DEPTH_TEST); use('sky'); light(); m4('back', seen.back); gl.drawArrays(gl.TRIANGLES, 0, 3); gl.enable(gl.DEPTH_TEST);
        things(solid, 0);
        gl.drawBuffers([gl.COLOR_ATTACHMENT0]); gl.enable(gl.BLEND); gl.depthMask(false);
        if (!grounded && seen.eye[1] > all[0][1]) { gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA); use('floor'); light(); m4('eye', seen.m); m4('toDark', toDark); f1('texel', texel); i1('dark', 2); bind(2, dark); f4('disc', [middle[0], all[0][1] - wide * 1e-4, middle[2], wide * 3]); gl.bindVertexArray(null); gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4); }
        if (clear.length) { gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA); const deep = new Map(clear.map(x => [x, dot(plus(point(x.n.m, ...plus(x.n.low, x.n.high).map(v => v / 2)), seen.eye, -1), seen.a.back)])); things([...clear].sort((a, b) => deep.get(a) - deep.get(b)), 1); }
        gl.disable(gl.BLEND); gl.disable(gl.DEPTH_TEST); gl.depthMask(true); gl.bindVertexArray(null);
        gl.bindFramebuffer(gl.FRAMEBUFFER, page); use('ink'); ['color', 'what', 'lies', 'depth'].forEach((n, i) => { i1(n, i + 4); bind(i + 4, t[n]); }); i1('inks', 0); bind(0, inks); m4('back', seen.back); f3('from', seen.eye); gl.uniform2f(drawing.size, W, H); f1('line', Math.max(2, 2.5 * H / Math.max(view.clientHeight, 1))); i1('inky', inked ? 1 : 0); gl.uniform2i(drawing.chosen, chosen ? chosen.draws[0] : 0, chosen ? chosen.draws[1] : 0); gl.drawArrays(gl.TRIANGLES, 0, 3);
        for (let i = 4; i < 8; i++) bind(i, null);
        gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, w, h); use('out'); i1('color', 0); bind(0, t.done); gl.drawArrays(gl.TRIANGLES, 0, 3);
    };
    // What is at that place, also if it is clear.
    const under = (x, y) => { if (!t) return null; const px = Math.round(x / view.clientWidth * W), py = Math.round((1 - y / view.clientHeight) * H), b = new Uint8Array(4);
        gl.bindFramebuffer(gl.FRAMEBUFFER, room); gl.viewport(0, 0, W, H); gl.enable(gl.SCISSOR_TEST); gl.scissor(px, py, 1, 1); gl.drawBuffers([gl.NONE, gl.COLOR_ATTACHMENT1, gl.NONE]); gl.enable(gl.DEPTH_TEST); gl.clearBufferfv(gl.COLOR, 1, [0, 0, 0, 0]); gl.clear(gl.DEPTH_BUFFER_BIT); things(draws, 2); gl.disable(gl.SCISSOR_TEST);
        gl.readBuffer(gl.COLOR_ATTACHMENT1); gl.readPixels(px, py, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, b); again(); const i = b[0] + b[1] * 256; return i ? draws[i - 1].n : null; };

    // ---- when to draw: only if something changed, and coarser while it goes on, if that is slow
    let asked = 0, last = 0, rough = 1, slow = 0, still = true;
    const fine = Math.min(2, Math.max(1, 3 / (devicePixelRatio || 1)));
    const again = () => { if (!asked) asked = requestAnimationFrame(frame); };
    const say = () => { if (move >= 0) { const m = moves[move]; el('along').value = Math.round((now - m.low) / (m.high - m.low || 1) * 1000); el('along').setAttribute('aria-valuetext', (now - m.low).toFixed(1) + ' of ' + (m.high - m.low).toFixed(1) + ' seconds'); } };
    function frame(at) { asked = 0; if (gl.isContextLost()) return; const step = Math.min(Math.max((at - last) / 1000, 0), 0.1); last = at; let busy = false;
        if (plays) { const m = moves[move]; now += step; if (now > m.high) now = m.low + (now - m.high) % (m.high - m.low || 1); pose(now); say(); busy = true; }
        if (goal) { const k = 1 - Math.exp(-step * 9); let left = 0; for (const c of ['far', 'yaw', 'pitch']) { const by = goal[c] - cam[c]; left += Math.abs(by) / (c === 'far' ? cam.far : 30); cam[c] += by * k; } const by = plus(goal.at, cam.at, -1); left += Math.hypot(...by) / cam.far; cam.at = plus(cam.at, by, k); if (left < 0.002) { cam = { ...goal }; goal = null; } busy = true; }
        busy = busy || holds.size > 0;
        if (busy && !still) { slow = slow * 0.9 + step * 100; if (slow > 32 && rough > 0.4) { rough *= 0.85; slow = 18; } } else slow = 16;
        draw(busy ? Math.min(fine, rough * (devicePixelRatio > 1.4 ? 1 : 1.5)) : fine); still = !busy;
        if (plays || goal) again(); else if (busy && !holds.size) again(); }
    const holds = new Map();

    // ---- hands
    const hint = el('hint'), told = el('told'); let hinted = false;
    const learnt = () => { if (hinted) return; hinted = true; hint.classList.add('gone'); setTimeout(() => hint.hidden = true, 700); };
    const turn = (x, y) => { goal = null; cam.yaw -= x * 0.4; cam.pitch = Math.min(Math.max(cam.pitch + y * 0.4, -89), 89); };
    const pan = (x, y) => { goal = null; const a = axes(cam), k = 2 * far() * Math.tan(fov / 2) / Math.max(view.clientHeight, 1); cam.at = plus(plus(cam.at, a.right, -x * k), a.top, y * k); };
    const zoom = k => { goal = null; cam.far = Math.min(Math.max(cam.far * k, wide * 0.004), wide * 30); };
    const size = v => { const a = v.map(Math.abs), m = Math.max(...a), [k, u, n] = m >= 1 ? [1, 'm', 2] : m >= 0.01 ? [100, 'cm', 1] : [1000, 'mm', 1]; return a.map(x => (x * k).toFixed(n).replace(/\.?0+$/, '')).join(' × ') + ' ' + u; };
    const choose = n => { chosen = n; told.hidden = !n; if (n) { let v; if (n.skin === undefined) v = [0, 2, 1].map(k => (n.high[k] - n.low[k]) * Math.hypot(n.m[k * 4], n.m[k * 4 + 1], n.m[k * 4 + 2])); else { const r = reach(n); v = [0, 2, 1].map(k => r[1][k] - r[0][k]); } told.children[0].textContent = n.name; told.children[1].textContent = size(v) + (v[2] * 1e4 < Math.max(...v) ? '' : ' high'); } again(); };
    let tap = null, two = 0;
    view.addEventListener('pointerdown', e => { if (e.button === 1) e.preventDefault(); try { view.setPointerCapture(e.pointerId); } catch (_) {} holds.set(e.pointerId, { x: e.clientX, y: e.clientY, pans: e.button > 0 || e.shiftKey }); tap = holds.size === 1 && e.button === 0 ? { x: e.clientX, y: e.clientY, at: e.timeStamp } : null; two = 0; view.classList.add('holds'); });
    view.addEventListener('pointermove', e => { const h = holds.get(e.pointerId); if (!h) return; const x = e.clientX - h.x, y = e.clientY - h.y;
        if (tap && Math.hypot(e.clientX - tap.x, e.clientY - tap.y) < (e.pointerType === 'mouse' ? 4 : 10)) return; tap = null; learnt(); h.x = e.clientX; h.y = e.clientY;
        if (holds.size === 1) { if (h.pans) pan(x, y); else turn(x, y); } else if (holds.size === 2) { const [a, b] = [...holds.values()], l = Math.hypot(a.x - b.x, a.y - b.y); if (two > 0 && l > 0) zoom(two / l); two = l; pan(x / 2, y / 2); } again(); });
    const gone = e => { if (!holds.delete(e.pointerId)) return; two = 0; if (!holds.size) view.classList.remove('holds'); if (tap && e.type === 'pointerup' && e.timeStamp - tap.at < 600) { const n = under(e.offsetX, e.offsetY); choose(n === chosen ? null : n); learnt(); } tap = null; again(); };
    view.addEventListener('pointerup', gone); view.addEventListener('pointercancel', gone); view.addEventListener('contextmenu', e => e.preventDefault());
    view.addEventListener('wheel', e => { e.preventDefault(); learnt(); zoom(Math.exp(Math.min(Math.max(e.deltaY * [1, 30, 400][e.deltaMode], -240), 240) * (e.ctrlKey ? 0.01 : 0.0012))); again(); }, { passive: false });
    const back = () => { goal = { ...first }; goal.yaw = cam.yaw + ((first.yaw - cam.yaw) % 360 + 540) % 360 - 180; last = performance.now(); choose(null); };
    const go = on => { plays = on && move >= 0; last = performance.now(); el('go').setAttribute('aria-label', plays ? 'Stop' : 'Play'); el('go').title = plays ? 'Stop' : 'Play'; el('go').querySelector('path').setAttribute('d', plays ? 'M7 5h4v14H7zM13 5h4v14h-4z' : 'M7 4.5v15l12.5-7.5z'); again(); };
    view.addEventListener('keydown', e => { const k = { ArrowLeft: [-14, 0], ArrowRight: [14, 0], ArrowUp: [0, -14], ArrowDown: [0, 14] }[e.key]; if (e.ctrlKey || e.metaKey || e.altKey) return; if (k) turn(...k); else if (e.key === '+' || e.key === '=') zoom(0.87); else if (e.key === '-') zoom(1.15); else if (e.key === ' ') go(!plays); else if (e.key === 'Escape') choose(null); else if (e.key === 'Home') back(); else return; e.preventDefault(); learnt(); again(); });
    el('back').onclick = back;
    if (document.fullscreenEnabled) { el('large').hidden = false; el('large').onclick = () => document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen().catch(() => {}); }
    if (moves.length) { el('plays').hidden = false; el('go').onclick = () => go(!plays); el('along').oninput = e => { go(false); const m = moves[move]; now = m.low + e.target.value / 1000 * (m.high - m.low); pose(now); if (chosen) choose(chosen); again(); };
        if (moves.length > 1) { const w = el('which'); w.hidden = false; moves.forEach((m, i) => { const o = document.createElement('option'); o.value = i; o.textContent = m.name; w.append(o); }); w.onchange = () => { move = +w.value; now = moves[move].low; pose(now); say(); go(true); }; } say(); }
    hint.hidden = false; setTimeout(learnt, 9000);
    new ResizeObserver(again).observe(view); view.addEventListener('webglcontextlost', e => e.preventDefault()); view.addEventListener('webglcontextrestored', () => location.reload());
    go(moves.length > 0 && !matchMedia('(prefers-reduced-motion: reduce)').matches);
};
const safely = () => { try { start(); } catch (e) { console.error(e); fail('The model can\'t be shown here.'); } };
const cover = el('first');
if (cover) { const b = el('turn'); b.hidden = false; cover.onclick = () => { cover.remove(); safely(); view.focus(); }; } else safely();
})();
