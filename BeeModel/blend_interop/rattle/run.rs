// The same as src/run.blood, with beemodelrt's reader.
use bee_exchange::*;
struct Out(String);
impl Out {
    fn word(&mut self, s: impl std::fmt::Display) { self.0 += &format!(" {s}"); }
    fn line(&mut self, s: impl std::fmt::Display) { self.0 += &format!("\n{s}"); }
    fn num(&mut self, v: f32) { self.word(format!("~{}", (v + 0.0).to_bits())); }
    fn nums(&mut self, name: &str, all: &[f64]) {
        self.line(format!("{name} {}", all.len()));
        if all.len() <= 48 { for v in all { self.num(*v as f32); } return; }
        let (mut one, mut two) = (0.0f64, 0.0f64);
        for (i, v) in all.iter().enumerate() { one += v; two += v.abs() * (i % 97 + 1) as f64; }
        self.num(one as f32); self.num(two as f32);
    }
    fn which(&mut self, i: Option<usize>) { match i { Some(k) => self.word(k), None => self.word("-") } }
    fn moves(&mut self, all: &[Moves]) {
        for m in all {
            self.line(format!("moves {} {} {}", m.prop, m.before, m.after));
            self.nums("keys", &m.keys.iter().flat_map(|k| [k.at, k.value, k.between as f32, k.left[0], k.left[1], k.right[0], k.right[1]]).map(|v| v as f64).collect::<Vec<f64>>());
        }
    }
    fn lie(&mut self, l: &Lie) { self.line(format!("lie {:?} {}| {} {}", l.from, l.named, l.boxed, l.edge)); for v in l.by { self.num(v); } }
    fn tone(&mut self, t: &Tone) { self.nums(&format!("tone {}", t.each), &flat(&t.steps)); if let Some(c) = &t.clear { self.tone(c); } }
    fn stuff(&mut self, s: &Stuff) {
        self.line(format!("stuff {}| {} {}", s.name, s.solid, s.dims));
        self.which(s.picture);
        self.nums("values", &[s.color[0], s.color[1], s.color[2], s.metallic, s.roughness, s.glass, s.ior, s.alpha, s.coat, s.coat_roughness, s.glow[0], s.glow[1], s.glow[2], s.strength].map(|v| v as f64));
        self.lie(&s.lie);
        if let Some(t) = &s.tone { self.tone(t); }
        self.moves(&s.moves);
        if let Some(w) = &s.web {
            self.line(format!("web {} / {}", w.maps.join("|"), w.lost.join("|")));
            for l in &w.edges { self.lie(l); }
            for k in &w.knots {
                self.line(format!("knot {} {}", k.kind, k.way));
                self.which(k.picture);
                self.num(k.at[0]); self.num(k.at[1]);
                for (name, v, from) in &k.ins { self.line(format!("into {name}")); for v in v { self.num(*v); } if let Some(f) = from { self.word(format!("{} {}", f.0, f.1)); } }
                if !k.stops.is_empty() { self.nums("stops", &k.stops.iter().flat_map(|p| [p.0, p.1[0], p.1[1], p.1[2]]).map(|v| v as f64).collect::<Vec<f64>>()); }
            }
            if let Some(b) = &w.instead { self.stuff(b); }
            self.line("end of web");
        }
    }
    fn shape(&mut self, s: &Shape) {
        let whole = |l: &[u32]| l.iter().map(|v| *v as f64).collect::<Vec<f64>>();
        self.line(format!("shape {}", s.smooth));
        self.nums("points", &flat(&s.points));
        self.nums("starts", &whole(&s.starts));
        self.nums("corners", &whole(&s.corners));
        self.nums("uv", &flat(&s.uv));
        for n in &s.others { self.nums(&format!("map {}", n.0), &flat(&n.1)); }
        self.nums("slots", &s.slots.iter().map(|v| *v as f64).collect::<Vec<f64>>());
        self.nums("seams", &s.seams.iter().flatten().map(|v| *v as f64).collect::<Vec<f64>>());
        self.nums("flat", &s.flat.iter().map(|v| if *v { 1.0 } else { 0.0 }).collect::<Vec<f64>>());
        self.nums("marks", &s.marks.iter().flat_map(|m| [m.0[0] as f64, m.0[1] as f64, if m.1 { 1.0 } else { 0.0 }, m.2 as f64]).collect::<Vec<f64>>());
        self.nums("looks", &flat(&s.looks));
        self.nums("share starts", &whole(&s.shares.0));
        self.nums("shares", &s.shares.1.iter().flat_map(|w| [w.0 as f64, w.1 as f64]).collect::<Vec<f64>>());
    }
    fn thing(&mut self, t: &Thing) {
        self.line(format!("thing {}|{}| {} {} {} {} {}", t.name, t.group, t.locked, t.shown, t.unseen, t.shadowless, t.kept_from));
        self.which(t.folder); self.which(t.parent);
        match &t.kind {
            Kind::Shape(i) => self.line(format!("is a shape {i}")),
            Kind::Light { lamp, color, power, size, height, cone, soft } => { self.line(format!("is a light {lamp}")); for v in [color[0], color[1], color[2], *power, *size, *height, *cone, *soft] { self.num(v); } }
            Kind::Camera { length, stop, focus, wide, shift, near } => { self.line("is a camera"); for v in [*length, *stop, *focus, *wide, shift[0], shift[1], *near] { self.num(v); } }
            Kind::Empty(l) => { self.line("is an empty"); self.num(*l); }
            Kind::Bone { long, rest } => { self.line("is a bone"); self.num(*long); self.nums("rest", rest); }
        }
        self.nums("matrix", &t.matrix);
        self.line("stuffs"); for s in &t.stuffs { self.which(*s); }
        for c in &t.changes { self.line(format!("change {} {} {}", c.name, c.on, c.drawn)); self.which(c.thing); for v in &c.values { self.word(v.0); for x in v.1 { self.num(x); } } }
        if !t.pullers.is_empty() { self.line("pullers"); } for p in &t.pullers { self.which(*p); }
        if let Some((a, b)) = &t.own { self.nums("fix", a); self.nums("own", b); }
        self.moves(&t.moves);
        if !t.places.is_empty() { self.nums("places", &t.places.iter().flat_map(|p| std::iter::once(p.0 as f64).chain(p.1)).collect::<Vec<f64>>()); }
        if let Some(f) = &t.falls { self.line(format!("falls {} {} {}", f.falls, f.shape, f.stands)); for v in [f.mass, f.friction, f.bounce, f.drag, f.spin_drag, f.until] { self.num(v); } }
        if let Some(h) = &t.joint { self.line(format!("joint {} {} {} {} {}", h.kind, h.who, h.on, h.ends, h.meet)); for v in [h.low, h.high, h.speed, h.force, h.breaks] { self.num(v); } }
    }
    fn world(&mut self, w: &World) {
        for l in &w.lost.list { self.line(format!("lost {}|{}|{}", l.what, l.count, l.names.join("|"))); }
        for f in &w.folders { self.line(format!("folder {}| {}", f.name, f.color)); self.which(f.inside); }
        for p in &w.photos { let d = p.data.as_deref().unwrap_or(&[]); self.line(format!("photo {}|{}| {} {}", p.name, p.path, d.len(), d.iter().map(|b| *b as u64).sum::<u64>())); }
        self.line("world");
        self.which(w.camera); self.which(w.around);
        if let Some(s) = w.size { self.word(format!("{} {}", s.0, s.1)); }
        self.num(w.strength); self.num(w.turn);
        for c in [w.sky, w.gravity].into_iter().flatten() { for v in c { self.num(v); } }
        if let Some(f) = w.film { self.line(format!("film {} {}", f.0, f.1)); self.num(f.2); self.num(f.3); }
        if let Some(l) = &w.look {
            self.line(format!("look {} {}", l.film, l.look)); self.num(l.exposure); self.num(l.gamma);
            if let Some(b) = &l.bends { self.line(format!("bends {}", b.on)); for v in b.black.into_iter().chain(b.white) { self.num(v); } for l in &b.lines { self.line("bend"); for p in l { self.num(p.0); self.num(p.1); self.word(p.2); } } }
        }
        for s in &w.stuffs { self.stuff(s); }
        for s in &w.shapes { self.shape(s); }
        for t in &w.things { self.thing(t); }
    }
}
fn flat<const N: usize>(all: &[[f32; N]]) -> Vec<f64> { all.iter().flatten().map(|v| *v as f64).collect() }
fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let mut names: Vec<String> = std::fs::read_dir(&args[0]).unwrap().map(|e| e.unwrap().file_name().into_string().unwrap()).filter(|n| [".blend", ".glb", ".gltf"].iter().any(|e| n.ends_with(e))).collect();
    names.sort();
    let mut o = Out(String::new());
    for n in names {
        let data = std::fs::read(format!("{}/{n}", args[0])).unwrap();
        o.line(format!("== {n}"));
        let whole = !n.ends_with(".blend");
        let files: Vec<(String, Vec<u8>)> = if whole { gltf_needs(&data) } else { blend_needs(&data, "") }.into_iter().filter_map(|p| Some((p.clone(), std::fs::read(format!("{}/beside/{p}", args[0])).ok()?))).collect();
        o.word(is_old_blend(&data));
        match std::panic::catch_unwind(|| if whole { read_gltf(&data, "x", &files) } else { read_blend(&data, &files) }) { Ok(Ok(w)) => o.world(&w), Ok(Err(e)) => o.line(format!("no: {e}")), Err(_) => o.line("panic") }
    }
    std::fs::write(&args[1], o.0).unwrap();
}
