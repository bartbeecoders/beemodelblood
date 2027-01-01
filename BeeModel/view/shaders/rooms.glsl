// Rooms behind a pane that is flat: rooms.blood of the scene, line by line, so that both give the same.
const uint HOMES = 0, SHOPS = 2;
struct Inside { float far; vec3 looks, color; float shines; };
vec3 paint_(float r) { const vec3 C[7] = vec3[7](vec3(0.80, 0.72, 0.58), vec3(0.50, 0.58, 0.46), vec3(0.44, 0.54, 0.64), vec3(0.70, 0.42, 0.30), vec3(0.82, 0.81, 0.77), vec3(0.76, 0.58, 0.28), vec3(0.72, 0.50, 0.48)); return C[min(uint(r * 6.999), 6u)]; }
vec3 goods_(float x, float y, float k) { vec3 r = dots_(vec3(x, y, k)); return paint_(r.x) * (0.35 + 0.65 * r.y); }
void ball_(inout Inside i, vec3 from, vec3 way, vec3 at, vec3 size, vec3 color, float shines) {
    vec3 o = (from - at) / size, e = way / size;
    float a = dot(e, e), b = dot(o, e), d = b * b - a * (dot(o, o) - 1.0);
    if (!(d > 0.0)) return;
    float t = (-b - sqrt(d)) / a;
    if (t > 0.0 && t < i.far) i = Inside(t, normalize((o + e * t) / size), color, shines);
}
float some_(float v) { return abs(v) > 1e-6 ? v : v < 0.0 ? -1e-6 : 1e-6; }
void box_(inout Inside i, vec3 from, vec3 way, vec3 at, vec3 half_, vec3 color) {
    vec3 w = vec3(some_(way.x), some_(way.y), some_(way.z)), m = (at - from) / w, k = abs(half_ / w), n = m - k, f = m + k;
    float near = max(n.x, max(n.y, n.z)), far = min(f.x, min(f.y, f.z));
    if (!(near < far) || near <= 0.0 || near >= i.far) return;
    i = Inside(near, near == n.x ? vec3(w.x > 0.0 ? -1 : 1, 0, 0) : near == n.y ? vec3(0, -1, 0) : vec3(0, 0, w.z > 0.0 ? -1 : 1), color, 0.0);
}
vec3 shelved_(float a, float z, float high, float wide, float k, vec3 wood) {
    float row = floor(z / high), up = z / high - row;
    if (up < 0.12) return wood;
    float col = floor(a / wide);
    vec3 c = goods_(col, row, k);
    float tall = 0.45 + 0.5 * dots_(vec3(col, row, k + 1.0)).z;
    return up > tall || fract(a / wide) < 0.08 ? wood * 0.35 : c;
}
Inside furnished_(uint kind, vec3 from, vec3 way, float wide, float high, float deep, vec3 paint, vec3 f, vec3 g, vec3 c, float k, vec3 sort) {
    float half_ = wide * 0.5;
    float tx = abs(way.x) > 1e-6 ? ((way.x > 0.0 ? half_ : -half_) - from.x) / way.x : 1e9;
    float tz = abs(way.z) > 1e-6 ? ((way.z > 0.0 ? high : 0.0) - from.z) / way.z : 1e9;
    float ty = deep / way.y, t = max(min(tx, min(ty, tz)), 0.0);
    vec3 h = from + way * t, wood = vec3(0.36, 0.22, 0.12);
    float left = f.x < 0.5 ? -1.0 : 1.0;
    Inside i = Inside(t, vec3(0, -1, 0), paint, 0.0);
    // Each shop has goods of its own size on its shelves, from books to boxes.
    float big = 0.07 + 0.42 * sort.x * sort.x, tall = 0.34 + 0.4 * sort.y;
    if (t == ty) {
        if (kind == SHOPS) i.color = shelved_(h.x + 50.0, h.z, tall, big, k, wood);
        else if (h.z < 0.1) i.color = vec3(0.8, 0.8, 0.78);
        else if (abs(h.x - left * half_ * 0.55) < 0.42 && h.z < 2.05) i.color = kind == HOMES ? vec3(0.62, 0.50, 0.36) : vec3(0.30, 0.34, 0.38);
        else {
            float x = abs(h.x + left * half_ * 0.35) - 0.2 - 0.25 * f.y, z = abs(h.z - 1.6) - 0.18 - 0.14 * f.z;
            if (x < 0.0 && z < 0.0) i.color = max(x, z) > -0.04 ? vec3(0.16, 0.12, 0.09) : goods_(floor(h.x * 4.0), floor(h.z * 4.0), k);
        }
    } else if (t == tx) {
        i.looks = vec3(way.x > 0.0 ? -1 : 1, 0, 0);
        if (kind == SHOPS || (kind == HOMES && g.x < 0.45 && h.x * left > 0.0 && h.y > 0.7 && h.y < 2.3 && h.z < 2.0)) i.color = shelved_(h.y + 50.0, h.z, kind == SHOPS ? tall : 0.34, kind == SHOPS ? big : 0.07, k + 9.0, wood);
    } else if (way.z < 0.0) {
        i.looks = vec3(0, 0, 1);
        i.color = kind != HOMES ? vec3(0.36, 0.37, 0.39) : abs(h.x) < wide * 0.28 && abs(h.y - deep * 0.5) < deep * 0.24 ? paint_(g.x) * 0.7 : vec3(0.40, 0.26, 0.15);
    } else {
        i.looks = vec3(0, 0, -1);
        i.color = vec3(0.84, 0.83, 0.80);
        // Long lamps in rows, as offices have them.
        if (kind != HOMES && fract(h.x / 1.5 + 0.1) < 0.2 && fract(h.y / 2.0) < 0.7) i.shines = 1.8;
    }
    if (kind == HOMES) {
        ball_(i, from, way, vec3(0, deep * 0.45, high - 0.55), vec3(0.24, 0.24, 0.15), vec3(1.0, 0.95, 0.88), 2.4);
        box_(i, from, way, vec3(0, deep * 0.45, high - 0.2), vec3(0.012, 0.012, 0.2), vec3(0.1));
        float x = (f.y - 0.5) * max(wide - 1.7, 0.0), y = deep * (0.42 + 0.2 * f.z);
        vec3 couch = paint_(c.y) * 0.8;
        box_(i, from, way, vec3(x, y, 0.24), vec3(0.8, 0.4, 0.24), couch);
        box_(i, from, way, vec3(x, y + 0.32, 0.48), vec3(0.8, 0.1, 0.4), couch * 0.85);
        box_(i, from, way, vec3(-left * max(half_ - 0.5, 0.0) * 0.9, deep - 0.22, 0.5 + 0.5 * g.x), vec3(0.42, 0.2, 0.5 + 0.5 * g.x), wood * (0.7 + 0.8 * f.z));
    } else if (kind == SHOPS) box_(i, from, way, vec3(left * half_ * 0.3, deep * 0.55, 0.48), vec3(min(half_ * 0.45, 1.2), 0.3, 0.48), vec3(0.55, 0.36, 0.20));
    else for (int j = 0; j < 2; j++) {
        float y = deep * (j == 0 ? 0.3 : 0.72);
        box_(i, from, way, vec3(0, y, 0.72), vec3(half_ * 0.62, 0.36, 0.03), vec3(0.72, 0.68, 0.60));
        box_(i, from, way, vec3(-half_ * 0.3, y, 1.0), vec3(0.27, 0.02, 0.17), vec3(0.06, 0.07, 0.09));
        box_(i, from, way, vec3(half_ * 0.32, y, 1.0), vec3(0.27, 0.02, 0.17), vec3(0.06, 0.07, 0.09));
    }
    // Now and then somebody stands there.
    if (g.y < (kind == SHOPS ? 0.5 : 0.28)) {
        float x = (c.y - 0.5) * wide * 0.6, y = 0.8 + max(deep * 0.5 - 0.8, 0.0) * g.z;
        ball_(i, from, way, vec3(x, y, 0.78), vec3(0.23, 0.15, 0.78), paint_(c.z) * 0.6, 0.0);
        ball_(i, from, way, vec3(x, y, 1.62), vec3(0.1, 0.11, 0.13), vec3(0.60, 0.40, 0.29) * (0.6 + 0.6 * c.z), 0.0);
    }
    return i;
}
// `q`: metres from the low corner of the box around it, `n`: where it looks, `d`: the way of the ray, or nothing; both in metres along its axes.
vec3 rooms_(uint kind, uint o, vec3 q, vec3 n, vec3 d, bool flat_, vec3 a0, float deep_, float lit_, float curtains, float window, vec3 light, float seed_) {
    if (!(dot(d, d) > 0.0)) d = -n;
    if (dot(n, d) > 0.0) n = -n;
    // No rooms are seen through a roof.
    if (abs(n.z) > 0.8 || !(abs(q.x) + abs(q.y) + abs(q.z) < 1e6)) return vec3(o == 0u ? 0.04 : 0.0);
    bool side = abs(n.x) > abs(n.y);
    float out_ = side ? n.x : n.y, into = out_ < 0.0 ? 1.0 : -1.0, wide = max(side ? a0.y : a0.x, 0.3), high = max(a0.z, 0.3), along = side ? q.y : q.x, col = floor(along / wide), row = floor(q.z / high);
    vec3 from = vec3(along - (col + 0.5) * wide, 0, q.z - row * high), way = vec3(side ? d.y : d.x, max((side ? d.x : d.y) * into, 0.03), d.z);
    float wall = (side ? 2.0 : 0.0) + (out_ < 0.0 ? 1.0 : 0.0), seed = floor(seed_) * 8.0, who = col + wall * 512.0;
    vec3 r = dots_(vec3(who, row, seed)), f = dots_(vec3(who, row, seed + 1.0)), g = dots_(vec3(who, row, seed + 2.0)), c = dots_(vec3(who, row, seed + 3.0));
    bool lit = r.z < lit_;
    vec3 paint = kind == HOMES ? paint_(r.x) : kind == SHOPS ? vec3(0.78, 0.74, 0.68) : vec3(0.74, 0.76, 0.78);
    vec3 tint = kind == HOMES ? vec3(1.0, 0.60 + 0.24 * g.y, 0.28 + 0.34 * g.y) : kind == SHOPS ? vec3(1.0, 0.84, 0.62) : vec3(0.92, 0.97, 0.90 + 0.1 * g.y);
    tint *= 0.75 + 0.5 * f.z;
    // Someone watches television.
    if (kind == HOMES && g.z < 0.1) tint = vec3(0.16, 0.28, 0.62);
    // Curtains hang just behind the glass.
    if (c.x < curtains) {
        float t = 0.12 / way.y, x = from.x + way.x * t, z = from.z + way.z * t, open = (window > 0.0 ? min(window, wide) : wide) * 0.5 * (1.0 - c.z);
        if (c.y < 0.6 ? abs(x) > open : z > high * (0.85 - 0.6 * c.z)) {
            vec3 cloth = paint_(c.y * 1.7 - floor(c.y * 1.7)) * 0.5 + vec3(0.42, 0.41, 0.38);
            float fold = flat_ ? 0.9 : c.y < 0.6 ? 0.82 + 0.18 * sin(x * 27.0) : 0.92;
            if (o == 0u) return cloth * (0.6 * fold);
            return lit ? cloth * tint * light * ((flat_ ? 0.5 : 0.62 - 0.35 * abs(z / high - 0.6)) * fold) : vec3(0);
        }
    }
    float deep = max(deep_, 0.5) * (0.75 + 0.5 * r.y);
    Inside i = furnished_(kind, from, way, wide, high, deep, paint, f, g, c, seed + who * 3.0 + row * 5.0, dots_(vec3(0.0, 0.0, seed + 4.0)));
    vec3 there = from + way * i.far;
    if (o == 0u) return i.color * (flat_ ? 0.26 : 0.34 * exp(-0.34 * there.y));
    if (!lit) return vec3(0);
    float e = 1.0;
    if (i.shines > 0.0) e = i.shines;
    else if (flat_) e = i.looks.z > 0.5 ? 0.62 : abs(i.looks.x) > 0.5 ? 0.7 : 0.85;
    else {
        vec3 v = vec3(-there.x, deep * 0.45 - there.y, high - 0.5 - there.z);
        float l = dot(v, v), on = max(dot(i.looks, v) / max(sqrt(l), 1e-6), 0.0);
        e = kind == HOMES ? 0.22 + 2.0 * on / (1.0 + l) : 0.26 + 0.62 * on / (1.0 + l * 0.3);
    }
    return i.color * tint * light * e;
}
