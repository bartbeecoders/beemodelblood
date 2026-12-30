//! `run DIR [HANDS]`: lets the worlds in DIR fall with beemodelrt's physics, and writes where everything is after each frame.
//! The same as ../src/main.blood does with the Blood one.
use bee_physics::{pieces, Form, Ground, Hold, Hull, Joint, Quat, Thing, World, M3, V3};
struct Words { of: Vec<u32>, at: usize }
impl Words {
    fn u(&mut self) -> usize { self.at += 1; self.of[self.at - 1] as usize }
    fn f(&mut self) -> f32 { f32::from_bits(self.u() as u32) }
    fn v(&mut self) -> V3 { let (x, y, z) = (self.f(), self.f(), self.f()); V3::new(x, y, z) }
    fn q(&mut self) -> Quat { let (x, y, z, w) = (self.f(), self.f(), self.f(), self.f()); Quat { x, y, z, w } }
    fn points(&mut self) -> Vec<V3> { (0..self.u()).map(|_| self.v()).collect() }
    fn form(&mut self) -> Form {
        match self.u() {
            0 => { let m = self.v(); Form::Ball(m, self.f()) }
            1 => Form::Hull(Hull::around(&self.points()).unwrap()),
            2 => { let p = self.points(); let c: Vec<u32> = (0..self.u()).map(|_| self.u() as u32).collect(); Form::Ground(std::sync::Arc::new(Ground::new(&p, &c).unwrap())) }
            4 => { let p = self.points(); let c: Vec<u32> = (0..self.u()).map(|_| self.u() as u32).collect(); let (many, near) = (self.u(), self.f()); Form::Many(pieces(&p, &c, many, near).iter().map(|p| Form::Hull(Hull::around(p).unwrap())).collect()) }
            _ => Form::Many((0..self.u()).map(|_| self.form()).collect()),
        }
    }
}
fn main() {
    let dir = std::env::args().nth(1).unwrap();
    let mut files: Vec<_> = std::fs::read_dir(&dir).unwrap().map(|f| f.unwrap().path()).filter(|p| p.extension().map(|e| e == "world") == Some(true)).collect();
    files.sort();
    for p in files.iter() {
        let mut r = Words { of: std::fs::read_to_string(p).unwrap().split(' ').map(|w| w.parse().unwrap()).collect(), at: 0 };
        let frames = r.u();
        let mut w = World::new(r.v());
        if let Some(h) = std::env::args().nth(2) { w.hands(h.parse().unwrap()); }
        for _ in 0..r.u() { let still = r.u() == 1; let at = r.v(); let (mass, friction, bounce, drag, spin_drag) = (r.f(), r.f(), r.f(), r.f(), r.f()); let form = r.form(); w.add(Thing { at, form, still, mass, friction, bounce, drag, spin_drag }); }
        let broken: Vec<(usize, Vec<usize>, usize)> = (0..r.u()).map(|_| {
            let still = r.u() == 1; let at = r.v(); let (mass, friction, bounce, drag, spin_drag) = (r.f(), r.f(), r.f(), r.f(), r.f()); let form = r.form();
            let (holds, when) = (r.f(), r.u());
            let l = (0..r.u()).map(|_| (r.v(), (0..r.u()).map(|_| r.form()).collect())).collect();
            let (n, all) = w.glue(Thing { at, form, still, mass, friction, bounce, drag, spin_drag }, l, holds).unwrap_or((0, Vec::new()));
            (n, all, when)
        }).collect();
        let joints: Vec<Joint> = (0..r.u()).map(|_| {
            let (kind, who, on) = (r.u(), r.u(), r.u());
            let (k, c, at) = (r.f(), r.f(), r.v());
            let axes = M3 { x: r.v(), y: r.v(), z: r.v() };
            let (to, length, ends, low, high) = (r.v(), r.f(), r.u() == 1, r.f(), r.f());
            let hold = match kind { 0 => Hold::Fixed, 1 => Hold::Point, 2 => Hold::Hinge, 3 => Hold::Slider, 4 => Hold::Spring(k, c), _ => Hold::Rope };
            Joint { hold, who, on: on.checked_sub(1), at, axes, to, length, limits: if ends { Some((low, high)) } else { None }, speed: r.f(), force: r.f(), breaks: r.f(), meet: r.u() == 1 }
        }).collect();
        let shoves: Vec<(usize, V3, V3)> = (0..r.u()).map(|_| (r.u(), r.v(), r.v())).collect();
        let carried: Vec<(usize, usize, usize)> = (0..r.u()).map(|_| (r.u(), r.u(), r.u())).collect();
        let led: Vec<(usize, Vec<(V3, Quat)>)> = (0..r.u()).map(|_| (r.u(), (0..frames).map(|_| (r.v(), r.q())).collect())).collect();
        for (i, _, on) in carried.iter() { w.carry(*i); if *on > 0 { w.ride(*i, *on - 1); } }
        let joints: Vec<Option<usize>> = joints.into_iter().map(|j| w.join(j)).collect();
        w.anchor();
        for (i, v, s) in shoves.iter() { w.shove(*i, *v, *s); }
        let (mut out, mut took) = (String::new(), 0.0);
        for k in 0..frames {
            for (i, until, _) in carried.iter() { if *until == k { w.free(*i); } }
            for (i, _, when) in broken.iter() { if *when == k + 1 { w.burst(*i); } }
            let to: Vec<(usize, V3, Quat)> = led.iter().map(|l| (l.0, l.1[k].0, l.1[k].1)).collect();
            let t = std::time::Instant::now();
            w.go(1.0 / 24.0, &to);
            took += t.elapsed().as_secs_f64() * 1000.0;
            let mut l: Vec<String> = Vec::new();
            for i in 0..w.len() { let (p, q) = w.place(i); for f in [p.x, p.y, p.z, q.x, q.y, q.z, q.w].iter() { l.push(f.to_bits().to_string()); } l.push((w.rests(i) as u8).to_string()); }
            for j in joints.iter() { l.push(j.map(|j| w.is_broken(j) as u8 + 1).unwrap_or(0).to_string()); }
            for b in broken.iter() { for i in b.1.iter() { l.push((w.is_loose(*i) as u8).to_string()); } }
            l.push(w.touching().to_string());
            out += &l.join(" "); out.push('\n');
        }
        std::fs::write(p.with_extension("rattle"), format!("{:.0}\n{}", took, out)).unwrap();
    }
}
