#!/usr/bin/env python3
"""Writes ../src/lots8.blood and lots4.blood from lots.template: Blood has no generics over a number of lanes, and no macros."""
import pathlib
here = pathlib.Path(__file__).parent
text = (here / "lots.template").read_text()
for n in (8, 4):
    t = text.replace("{N}", str(n)).replace("{L}", f"simd<f32, {n}>").replace("{M}", f"simd<bool, {n}>").replace("{S}", f"std.simd.f32x{n}").replace("{B}", f"std.simd.boolx{n}")
    each = lambda f: ", ".join(f.replace("$", str(k)) for k in range(n))
    out = []
    for line in t.split("\n"):
        while "EACH(" in line:
            i = line.index("EACH("); d = 1; j = i + 5
            while d: d += {"(": 1, ")": -1}.get(line[j], 0); j += 1
            line = line[:i] + "[" + each(line[i + 5:j - 1]) + "]" + line[j:]
        out.append(line)
    (here.parent / "src" / f"lots{n}.blood").write_text("\n".join(out))
