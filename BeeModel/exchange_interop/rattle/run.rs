// The same as src/run.blood, with beemodelrt's readers.
use std::fmt::Write;
fn bits(out: &mut String, all: &[f32]) { for v in all { write!(out, " {}", v.to_bits()).unwrap(); } }
fn list<T: std::fmt::Display>(out: &mut String, name: &str, all: &[T]) { write!(out, "\n{name}").unwrap(); for v in all { write!(out, " {v}").unwrap(); } }
fn solids(out: &mut String, data: &[u8]) {
    let w = match bee_exchange::read_step(data, "it", 32.0, &std::sync::atomic::AtomicBool::new(false)) { Ok(w) => w, Err(why) => { writeln!(out, "no: {why}").unwrap(); return; } };
    let or = |i: Option<usize>| i.map_or("-".to_string(), |i| i.to_string());
    for l in &w.lost.list { writeln!(out, "lost {}|{}|{}", l.what, l.count, l.names.join("|")).unwrap(); }
    for f in &w.folders { writeln!(out, "folder {} {}", f.name, or(f.inside)).unwrap(); }
    for s in &w.stuffs {
        out.push_str("stuff");
        for c in s.color { write!(out, " {}", (c * 10000.0).round() as i64).unwrap(); }
        bits(out, &[s.alpha]);
        out.push('\n');
    }
    for t in &w.things {
        let bee_exchange::Kind::Shape(shape) = &t.kind else { continue };
        write!(out, "thing {}|{}|{}|{shape}\nmatrix", t.name, t.group, or(t.folder)).unwrap();
        bits(out, &t.matrix.map(|v| v as f32 + 0.0));
        list(out, "stuffs", &t.stuffs.iter().map(|s| or(*s)).collect::<Vec<String>>());
        out.push('\n');
    }
    for p in &w.shapes {
        write!(out, "shape {}\npoints", p.smooth).unwrap();
        for q in &p.points { bits(out, &q.map(|v| v + 0.0)); }
        list(out, "starts", &p.starts);
        list(out, "corners", &p.corners);
        list(out, "slots", &p.slots);
        list(out, "marks", &p.marks.iter().flat_map(|m| m.0).collect::<Vec<u32>>());
        out.push_str("\nlooks");
        for q in &p.looks { bits(out, &q.map(|v| v + 0.0)); }
        out.push('\n');
    }
}
fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let mut names: Vec<String> = std::fs::read_dir(&args[0]).unwrap().map(|e| e.unwrap().file_name().into_string().unwrap()).collect();
    names.sort();
    let mut out = String::new();
    for n in names {
        let data = std::fs::read(format!("{}/{n}", args[0])).unwrap();
        writeln!(out, "== {n}").unwrap();
        if n.ends_with(".mtl") {
            let (all, pictures) = bee_exchange::colors(&data);
            for (n, p) in all {
                out.push_str(&n);
                bits(&mut out, &p.color.map(|v| v + 0.0));
                bits(&mut out, &[p.metallic.unwrap_or(-1.0), p.roughness.unwrap_or(-1.0), p.alpha]);
                bits(&mut out, &p.glow.map(|v| v + 0.0));
                out.push('\n');
            }
            for (n, p) in pictures { writeln!(out, "picture {n}|{p}").unwrap(); }
            continue;
        }
        if n.ends_with(".pic") {
            match bee_exchange::read_picture(&data) {
                Err(w) => writeln!(out, "no: {}", w.replace("HDR, EXR, ", "")).unwrap(),
                Ok(p) => { write!(out, "{} {}", p.w, p.h).unwrap(); for d in &p.dots { write!(out, " {},{},{},{}", d[0], d[1], d[2], d[3]).unwrap(); } out.push('\n'); }
            }
            continue;
        }
        if n.ends_with(".step") { solids(&mut out, &data); continue; }
        match if n.ends_with(".obj") { bee_exchange::read_obj(&data, "it") } else { bee_exchange::read_stl(&data, "it") } {
            Err(w) => writeln!(out, "no: {w}").unwrap(),
            Ok(f) => {
                writeln!(out, "libraries {}\nlost {}", f.libraries.join("|"), f.lost.join("|")).unwrap();
                for p in f.parts {
                    write!(out, "part {} {}\nmaterials {}\npoints", p.name, p.smooth, p.materials.join("|")).unwrap();
                    for q in &p.points { bits(&mut out, q); }
                    list(&mut out, "starts", &p.starts);
                    list(&mut out, "corners", &p.corners);
                    out.push_str("\nmap");
                    for q in &p.uv { bits(&mut out, q); }
                    list(&mut out, "slots", &p.slots);
                    list(&mut out, "flat", &p.flat);
                    out.push('\n');
                }
            }
        }
    }
    std::fs::write(&args[1], out).unwrap();
}
