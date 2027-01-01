// A direction in two numbers from -1 to 1, and back.
vec2 oct(vec3 d) { d /= abs(d.x) + abs(d.y) + abs(d.z); return d.z >= 0.0 ? d.xy : (1.0 - abs(d.yx)) * vec2(d.x >= 0.0 ? 1.0 : -1.0, d.y >= 0.0 ? 1.0 : -1.0); }
vec3 unoct(vec2 e) { vec3 d = vec3(e, 1.0 - abs(e.x) - abs(e.y)); if (d.z < 0.0) d.xy = (1.0 - abs(d.yx)) * vec2(d.x >= 0.0 ? 1.0 : -1.0, d.y >= 0.0 ? 1.0 : -1.0); return normalize(d); }
