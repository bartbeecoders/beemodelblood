//! The same as `../src/run.blood`, with the modifiers of beemodelrt.
use bee_scene::{Marked, Mat4, Mesh, Modifier, Vec3};
use std::fmt::Write;
struct Reader { of: Vec<u32>, at: usize }
impl Reader {
    fn n(&mut self) -> u32 { self.at += 1; self.of[self.at - 1] }
    fn f(&mut self) -> f32 { f32::from_bits(self.n()) }
}
fn mesh_of(r: &mut Reader) -> Mesh {
    let points = (0..r.n()).map(|_| { let x = r.f(); let y = r.f(); Vec3::new(x, y, r.f()) }).collect();
    let (mut starts, mut corners) = (vec![0], Vec::new());
    for _ in 0..r.n() { for _ in 0..r.n() { corners.push(r.n()); } starts.push(corners.len() as u32); }
    let mut m = Mesh::from_parts(points, starts, corners).unwrap();
    let n = r.n();
    if n > 0 { let mut flat = vec![false; m.count()]; for _ in 0..n { flat[r.n() as usize] = true; } m = m.with_flat(Some(flat)); }
    let marks: Vec<Marked> = (0..r.n()).map(|_| { let a = r.n(); let b = r.n(); let how = r.n(); Marked { ends: [a, b], sharp: how & 1 != 0, crease: r.f() } }).collect();
    m.with_marks(marks)
}
fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mut out = String::new();
    for line in std::fs::read_to_string(&args[1]).unwrap().lines() {
        let mut r = Reader { of: line.split_whitespace().map(|w| w.parse().unwrap()).collect(), at: 0 };
        let m = mesh_of(&mut r);
        let map = (0..m.corners()).map(|i| [(i * 7 % 11) as f32 / 11.0, (i * 5 % 13) as f32 / 13.0]).collect();
        let mut m = m.with_map(Some(map));
        let mut said = String::new();
        for _ in 0..r.n() {
            let kind = r.n() as usize;
            let v: Vec<f32> = (0..r.n()).map(|_| r.f()).collect();
            // After a Boolean comes the other object.
            let other = if kind == 5 { let o = mesh_of(&mut r); let mut t = Mat4::identity(); for i in 0..16 { t.m[i] = r.f(); } let x = r.f(); let y = r.f(); Some((o, t, Vec3::new(x, y, r.f()))) } else { None };
            match Modifier::from_values(kind, true, &v, None).unwrap().run(&m, other.as_ref()) { Ok(n) => m = n, Err(w) => write!(said, "# {} ", w).unwrap() }
        }
        write!(out, "{} ", m.points().len()).unwrap();
        for p in m.points().iter() { write!(out, "{} {} {} ", p.x.to_bits(), p.y.to_bits(), p.z.to_bits()).unwrap(); }
        write!(out, "{} ", m.count()).unwrap();
        for f in 0..m.count() { write!(out, "{} ", m.face(f).len()).unwrap(); for c in m.face(f) { write!(out, "{} ", c).unwrap(); } }
        let flat: Vec<usize> = (0..m.count()).filter(|f| m.is_flat(*f)).collect();
        write!(out, "{} ", flat.len()).unwrap();
        for f in flat { write!(out, "{} ", f).unwrap(); }
        write!(out, "{} ", m.marks().len()).unwrap();
        for k in m.marks() { write!(out, "{} {} {} {} ", k.ends[0], k.ends[1], k.sharp as u32, k.crease.to_bits()).unwrap(); }
        out.push_str("@ ");
        if let Some(u) = m.map() { for u in u { write!(out, "{} {} ", u[0].to_bits(), u[1].to_bits()).unwrap(); } }
        out.push_str(&said);
        out.push('\n');
    }
    std::fs::write(&args[2], out).unwrap();
}
