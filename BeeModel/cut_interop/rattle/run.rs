//! The same as `../src/run.blood`, with beemodelrt's own.
use bee_scene::{distances, falloff, Camera, Knife, Marked, Mat4, Mesh, Modifier, Sight, Under, Vec3};
use std::fmt::Write;
struct Reader { of: Vec<u32>, at: usize }
impl Reader {
    fn n(&mut self) -> u32 { self.at += 1; self.of[self.at - 1] }
    fn f(&mut self) -> f32 { f32::from_bits(self.n()) }
    fn v(&mut self) -> Vec3 { let x = self.f(); let y = self.f(); Vec3::new(x, y, self.f()) }
}
fn mesh_of(r: &mut Reader) -> Mesh {
    let points = (0..r.n()).map(|_| r.v()).collect();
    let (mut starts, mut corners) = (vec![0], Vec::new());
    for _ in 0..r.n() { for _ in 0..r.n() { corners.push(r.n()); } starts.push(corners.len() as u32); }
    let mut m = Mesh::from_parts(points, starts, corners).unwrap();
    let n = r.n();
    if n > 0 { let mut flat = vec![false; m.count()]; for _ in 0..n { flat[r.n() as usize] = true; } m = m.with_flat(Some(flat)); }
    let marks: Vec<Marked> = (0..r.n()).map(|_| { let a = r.n(); let b = r.n(); let how = r.n(); Marked { ends: [a, b], sharp: how & 1 != 0, crease: r.f() } }).collect();
    let map = (0..m.corners()).map(|i| [(i * 7 % 11) as f32 / 11.0, (i * 5 % 13) as f32 / 13.0]).collect();
    m.with_marks(marks).with_map(Some(map))
}
fn vecs(out: &mut String, l: &[Vec3]) { for v in l { write!(out, "{} {} {} ", v.x.to_bits(), v.y.to_bits(), v.z.to_bits()).unwrap(); } }
fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mut out = String::new();
    for line in std::fs::read_to_string(&args[1]).unwrap().lines() {
        let mut r = Reader { of: line.split_whitespace().map(|w| w.parse().unwrap()).collect(), at: 0 };
        let m = mesh_of(&mut r);
        let looks: Vec<Vec3> = (0..r.n()).map(|_| r.v()).collect();
        let m = m.with_looks(&looks);
        vecs(&mut out, &m.corner_looks(true));
        let on: Vec<bool> = (0..m.count()).map(|_| r.n() != 0).collect();
        out.push_str("@ "); vecs(&mut out, &m.looking_as(&on).corner_looks(true));
        out.push_str("@ "); vecs(&mut out, &m.looking_plain(&on).corner_looks(true));
        out.push_str("@ ");
        let kind = r.n() as usize;
        let v: Vec<f32> = (0..r.n()).map(|_| r.f()).collect();
        if let Ok(n) = Modifier::from_values(kind, true, &v, None).unwrap().run(&m, None) { vecs(&mut out, &n.corner_looks(true)); } else { vecs(&mut out, &m.corner_looks(true)); }
        out.push_str("@ ");
        let from: Vec<u32> = (0..r.n()).map(|_| r.n()).collect();
        let far = r.f();
        for d in distances(m.points(), &from) { write!(out, "{} {} {} ", d.0, d.1.to_bits(), falloff(d.1, far).to_bits()).unwrap(); }
        out.push_str("@ ");
        let mut c = Camera::new();
        c.yaw = r.f(); c.pitch = r.f(); c.distance = r.f(); c.flat = r.n() != 0;
        let mut to = Mat4::identity();
        for i in 0..16 { to.m[i] = r.f(); }
        let s = Sight::new(&c, &to, (800.0, 600.0));
        let mut k = Knife::new(&m);
        for _ in 0..r.n() {
            let how = r.n(); let x = r.f(); let y = r.f();
            if how == 2 { k.rest(); continue; }
            let at = k.mark(&s, (x, y), how == 1);
            match at.under { Under::Point(p) => write!(out, "p {} ", p), Under::Edge(e, _) => write!(out, "e {} ", e), Under::Face(f) => write!(out, "f {} ", f), Under::Nothing => write!(out, "n "), Under::Start => write!(out, "s ") }.unwrap();
            k.to(&s, at);
        }
        out.push_str(if k.has_cut() { "cut " } else { "whole " });
        out.push_str(if k.has_lost() { "lost " } else { "all " });
        let new = k.done().mapped_as(&m);
        let t = bee_scene::Topo::of(&new);
        for v in new.faces().starts.iter().chain(new.faces().corners.iter()) { write!(out, "{} ", v).unwrap(); }
        out.push_str("flat ");
        for f in 0..new.count() { if new.is_flat(f) { write!(out, "{} ", f).unwrap(); } }
        out.push_str("marks ");
        for k in new.marks() { write!(out, "{} {} {} {} ", k.ends[0], k.ends[1], k.sharp as u32, k.crease.to_bits()).unwrap(); }
        out.push_str("chosen ");
        match new.chosen() {
            Some(c) => { write!(out, "{} ", c.on.len()).unwrap(); for (p, on) in c.points(&new, &t).iter().enumerate() { if *on { write!(out, "{} ", p).unwrap(); } } }
            None => out.push_str("0 "),
        }
        out.push_str("@ "); vecs(&mut out, new.points());
        out.push_str("@ "); if let Some(u) = new.map() { for u in u { write!(out, "{} {} ", u[0].to_bits(), u[1].to_bits()).unwrap(); } }
        out.push_str("@ "); vecs(&mut out, &new.corner_looks(true));
        out.push('\n');
    }
    std::fs::write(&args[2], out).unwrap();
}
