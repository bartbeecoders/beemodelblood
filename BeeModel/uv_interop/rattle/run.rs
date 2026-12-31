//! The same as `../src/run.blood`, with beemodelrt's own.
use bee_scene::{Mesh, Vec3, How, Packing, Projection, Topo, measure, pack, project, unwrap};
use std::fmt::Write;
struct Reader { of: Vec<u32>, at: usize }
impl Reader {
    fn n(&mut self) -> u32 { self.at += 1; self.of[self.at - 1] }
    fn f(&mut self) -> f32 { f32::from_bits(self.n()) }
}
fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mut out = String::new();
    for line in std::fs::read_to_string(&args[1]).unwrap().lines() {
        let mut r = Reader { of: line.split_whitespace().map(|w| w.parse().unwrap()).collect(), at: 0 };
        let points = (0..r.n()).map(|_| { let x = r.f(); let y = r.f(); Vec3::new(x, y, r.f()) }).collect();
        let (mut starts, mut corners) = (vec![0], Vec::new());
        for _ in 0..r.n() { for _ in 0..r.n() { corners.push(r.n()); } starts.push(corners.len() as u32); }
        let seams = (0..r.n()).map(|_| { let a = r.n(); [a, r.n()] }).collect();
        let m = Mesh::from_parts(points, starts, corners).unwrap().with_seams(seams);
        let on: Vec<bool> = (0..m.count()).map(|_| r.n() != 0).collect();
        let x = r.f(); let y = r.f(); let long = Vec3::new(x, y, r.f());
        let how = r.n(); let axis = r.n() as usize; let most = r.f();
        let wide = r.f(); let gap = r.f(); let even = r.n() != 0; let turn = r.n() != 0;
        let t = Topo::of(&m);
        let began = std::time::Instant::now();
        let laid = match how {
            0 => unwrap(&m, &t, &on, long, How::Even), 1 => unwrap(&m, &t, &on, long, How::Angles), 2 => unwrap(&m, &t, &on, long, How::Smart(most)),
            3 => project(&m, &t, &on, long, Projection::Box), 4 => project(&m, &t, &on, long, Projection::Cylinder(axis)), _ => project(&m, &t, &on, long, Projection::Ball(axis)),
        };
        let took = began.elapsed();
        write!(out, "{} {} {} ", laid.islands, laid.closed, laid.tubes).unwrap();
        for i in laid.island.iter() { write!(out, "{} ", i).unwrap(); }
        let mut map = laid.map;
        for u in map.iter() { write!(out, "{} {} ", u[0].to_bits(), u[1].to_bits()).unwrap(); }
        let began = std::time::Instant::now();
        if how != 5 { pack(&m, &mut map, &laid.island, laid.islands, long, Packing { wide, gap, even, turn }); }
        let packed = began.elapsed();
        for u in map.iter() { write!(out, "{} {} ", u[0].to_bits(), u[1].to_bits()).unwrap(); }
        if let Some(q) = measure(&m.with_map(Some(map)), &t, &on, long, wide) {
            write!(out, "{} {} ", q.islands, q.flipped).unwrap();
            for v in [q.angle, q.size, q.used, q.twice] { write!(out, "{} ", v.to_bits()).unwrap(); }
        }
        writeln!(out, "# {} {}", took.as_micros(), packed.as_micros()).unwrap();
    }
    std::fs::write(&args[2], out).unwrap();
}
