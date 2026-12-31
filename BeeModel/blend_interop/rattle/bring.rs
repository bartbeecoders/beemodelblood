//! `bring scenes IN OUT`: every Blender and glTF file in the folder IN as a scene that beemodelrt would have of it, NAME.bee in the folder OUT;
//! and what it says that isn't there, or why there is none. `bring told IN OUT`: what is in all the .bee files of the folder IN, as text in
//! the one file OUT. What the Blood version doesn't have yet is left out: a sky of photographs.
use std::fmt::Write;
use std::path::Path;

fn files(from: &str, ends: &[&str]) -> Vec<String> {
    let mut l: Vec<String> = std::fs::read_dir(from).unwrap().map(|e| e.unwrap().file_name().into_string().unwrap()).filter(|n| ends.iter().any(|e| n.ends_with(e))).collect();
    l.sort();
    l
}
fn scenes(from: &str, to: &str) {
    use bee_ops::{Form, How, Incoming, Model};
    let mut told = String::new();
    for n in files(from, &[".blend", ".glb", ".gltf"]) {
        let data = std::fs::read(Path::new(from).join(&n)).unwrap();
        let how = How { selected: false, y_up: false, scale: 1.0, round: 32.0 };
        let got = Incoming::read(Form::of(&n).unwrap(), &data, &how, "x", |p| std::fs::read(Path::new(from).join("beside").join(p)).ok());
        let mut m = Model::new();
        let _ = write!(told, "\n== {}", n);
        match got.and_then(|g| m.bring(g, false, &n)) {
            Ok((says, lost)) => { let _ = write!(told, "\n{}", says); for l in lost { let _ = write!(told, "\n  {}", match l.split_once(": ") { Some((what, names)) => format!("{} ({})", what, names), None => l }); } std::fs::write(Path::new(to).join(format!("{}.bee", n)), m.snapshot().write("")).unwrap(); }
            Err(e) => { let _ = write!(told, "\nno: {}", e); }
        }
    }
    std::fs::write(Path::new(to).join("told"), told).unwrap();
}

fn num(o: &mut String, v: f32) { let _ = write!(o, " ~{}", (v + 0.0).to_bits()); }
fn nums(o: &mut String, name: &str, all: &[f32]) {
    let _ = write!(o, "\n{} {}", name, all.len());
    if all.len() <= 48 { for v in all { num(o, *v); } return; }
    let (mut one, mut two) = (0.0f64, 0.0f64);
    for (i, v) in all.iter().enumerate() { one += *v as f64; two += (*v as f64).abs() * (i % 97 + 1) as f64; }
    num(o, one as f32);
    num(o, two as f32);
}
fn wide(l: &[u32]) -> Vec<f32> { l.iter().map(|v| *v as f32).collect() }
/// Its name and what is in it.
fn picture(f: &bee_files::File, n: u32) -> String {
    let p = match (n as usize).checked_sub(1).and_then(|i| f.pictures.get(i)) { Some(p) => p, None => return "-".to_string() };
    let i = bee_exchange::read_picture(&p.1).unwrap();
    let (mut sum, mut more) = (0u64, 0u64);
    for (k, d) in i.dots.iter().flatten().enumerate() { sum += *d as u64; more += *d as u64 * (k as u64 % 97); }
    format!("{}| {} {} {} {}", p.0, i.w, i.h, sum, more)
}
fn net(o: &mut String, f: &bee_files::File, w: &[u32]) {
    let mut at = 1;
    for _ in 0..w[0] {
        let _ = write!(o, "\nnode {} {} {}", w[at], w[at + 1], w[at + 2]);
        for k in 3..5 { num(o, f32::from_bits(w[at + k])); }
        let (kind, many) = (w[at + 1], w[at + 5] as usize);
        at += 6;
        for i in 0..many { let v = &w[at + i * 5..]; let _ = write!(o, "\nin {} {}", v[3], v[4]); for k in 0..3 { num(o, f32::from_bits(v[k])); } }
        at += many * 5;
        let stops = w[at] as usize;
        nums(o, "stops", &w[at + 1..at + 1 + stops * 4].iter().map(|v| f32::from_bits(*v)).collect::<Vec<f32>>());
        at += 1 + stops * 4;
        if kind == 22 { let _ = write!(o, "\nof {}", picture(f, w[at])); at += 1; }
    }
}
fn shape(o: &mut String, s: &bee_files::Shape) {
    nums(o, "points", &s.points.concat());
    nums(o, "starts", &wide(&s.starts));
    nums(o, "corners", &wide(&s.corners));
    nums(o, "map", &s.map.concat());
    let slots: &[u16] = if s.slots.iter().all(|v| *v == 0) { &[] } else { &s.slots };
    nums(o, "slots", &slots.iter().map(|v| *v as f32).collect::<Vec<f32>>());
    nums(o, "seams", &wide(&s.seams.concat()));
    nums(o, "flat", &wide(&s.flat));
    nums(o, "leans", &s.leans.concat());
    nums(o, "pulls", &s.pulls.iter().flatten().flat_map(|p| [p.0 as f32, p.1]).collect::<Vec<f32>>());
    nums(o, "marks", &s.marks.iter().flat_map(|m| [m.0[0] as f32, m.0[1] as f32, m.1 as f32, m.2]).collect::<Vec<f32>>());
}
fn paint(o: &mut String, f: &bee_files::File, name: &str, from: usize, v: &[f32]) {
    let _ = write!(o, "\npaint {}|", name);
    nums(o, "values", &v[..v.len().min(from + 9)]);
    if v.len() > from + 9 { let _ = write!(o, "\nlies {}|", picture(f, v[from + 9] as u32)); for x in &v[from + 10..] { num(o, *x); } }
}
fn told(o: &mut String, f: &bee_files::File) {
    for d in f.folders.iter() { let _ = write!(o, "\nfolder {} {} {} {}", d.id, d.inside, d.color, d.name); }
    if let Some((c, v)) = &f.setup { let mut v = v.clone(); for i in [12, 13] { if let Some(v) = v.get_mut(i) { *v = 0.0; } } let _ = write!(o, "\nsetup {:?}", c); nums(o, "values", &v); }
    nums(o, "curves", &f.curves);
    // The Blood version stays within the film.
    let (first, last) = match &f.setup { Some((_, v)) if v.len() > 15 => (v[14], v[15]), _ => (1.0, 250.0) };
    let now = f.frame.max(first).min(last);
    nums(o, "frame", &[now]);
    let mut shown: Vec<String> = Vec::new();
    for (i, t) in f.things.iter().enumerate() {
        let _ = write!(o, "\nthing {}| {} {} {} {} {} {} {} {}", t.name, t.selected, t.smooth, t.visible, t.unseen, t.shadowless, t.kept_from, t.locked, t.folder);
        if let Some(g) = t.group { let _ = write!(o, " in {}", f.groups[g as usize]); }
        nums(o, "lies", &[t.at, t.turn, t.scale].concat());
        if let Some((p, m)) = &t.parent { nums(o, &format!("hangs {}", p), m); }
        if let Some((k, v)) = &t.lamp { nums(o, &format!("lamp {}", k), v); } else {
            nums(o, "color", &[&t.color[..], &t.surface[..]].concat());
            if let Some((n, v)) = &t.paint { paint(o, f, n, 0, v); }
            for (n, v) in t.more.iter() { paint(o, f, n, 5, v); }
            // Which others have the same: also those that beemodelrt has twice, for what is left out here.
            let mut text = String::new();
            shape(&mut text, &f.shapes[t.shape as usize]);
            match shown.iter().position(|s| *s == text) { Some(k) => { let _ = write!(o, "\nshape {}", k); } None => { o.push_str(&text); shown.push(text); } }
        }
        for w in f.wears.iter().filter(|w| w[0] as usize == i) { let _ = write!(o, "\nwears {}", w[1]); net(o, f, &f.nets[w[2] as usize]); }
        for m in t.modifiers.iter() { let n = [5, 8, 3, 3, 3, 1, 1, 2, 16, 1][m.kind as usize].min(m.values.len()); let _ = write!(o, "\nmodifier {} {} {:?}", m.kind, m.on, m.object); nums(o, "values", &m.values[..n]); }
        if !t.pullers.is_empty() { let _ = write!(o, "\npullers {:?}", t.pullers); }
        nums(o, "rigid", &t.rigid);
        if let Some((a, b, v)) = &t.joint { nums(o, &format!("joint {:?} {:?}", a, b), v); }
        for k in f.tracks.iter().filter(|k| k.thing as usize == i) { nums(o, &format!("track {}", k.prop), &k.keys.iter().flat_map(|k| [k.at, k.value, k.marks as f32, k.left[0], k.left[1], k.right[0], k.right[1]]).collect::<Vec<f32>>()); }
    }
}
/// Every .bee file of the folder in the forms of other programs, and what those can't hold.
fn exports(from: &str, to: &str) {
    use bee_ops::{Form, How, Model};
    let mut told = String::new();
    for n in files(from, &[".bee"]) {
        let data = std::fs::read(Path::new(from).join(&n)).unwrap();
        for (form, end) in [(Form::Glb, "glb"), (Form::Obj, "obj"), (Form::Stl, "stl"), (Form::Step, "step")] {
            let mut m = Model::new();
            match bee_ops::Opened::read(&data) { Ok(o) => m.open(o), Err(_) => continue }
            m.work_out();
            // Every other one with the other axis up, and smaller.
            let odd = n.len() % 2 == 1;
            let how = How { selected: false, y_up: odd != (form == Form::Obj), scale: if odd { 0.01 } else { 1.0 }, round: 32.0 };
            let _ = write!(told, "\n== {} {}", n, end);
            match m.snapshot().export(form, &how, &n) {
                Err(e) => { let _ = write!(told, "\nno: {}", e); }
                Ok(e) => {
                    let _ = write!(told, "\n{} open {} in {} crossed {} bare {} nets {} moving {} not {} cutters {} rough {}", e.objects, e.open, e.inside_out, e.crossed, e.bare, e.netted, e.moving, e.unmoved, e.cutters, e.rough);
                    std::fs::write(Path::new(to).join(format!("{}.{}", n, end)), e.data).unwrap();
                    if let Some(c) = e.colors { std::fs::write(Path::new(to).join(format!("{}.mtl", n)), c).unwrap(); }
                    for (q, p) in e.pictures.iter() { let _ = write!(told, "\npicture {} {}", q, p.file().len()); }
                }
            }
        }
    }
    std::fs::write(Path::new(to).join("told"), told).unwrap();
}
fn main() {
    let a: Vec<String> = std::env::args().collect();
    if a[1] == "scenes" { return scenes(&a[2], &a[3]); }
    if a[1] == "exports" { return exports(&a[2], &a[3]); }
    let mut o = String::new();
    for n in files(&a[2], &[".bee"]) { let _ = write!(o, "\n== {}", n); told(&mut o, &bee_files::read(&std::fs::read(Path::new(&a[2]).join(&n)).unwrap()).unwrap()); }
    std::fs::write(&a[3], o).unwrap();
}
