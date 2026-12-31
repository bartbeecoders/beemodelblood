//! `run DIR [HANDS]`: lets the worlds in DIR fall with beemodelrt's physics, and writes where everything is after each frame.
//! The same as ../src/main.blood does with the Blood one.
use bee_physics::{Blow, Cloth, Field, Jelly, Liquid, Meets, Source, pieces, Form, Ground, Hold, Hull, Joint, Quat, Thing, World, M3, V3};
struct Words { of: Vec<u32>, at: usize }
impl Words {
    fn u(&mut self) -> usize { self.at += 1; self.of[self.at - 1] as usize }
    fn f(&mut self) -> f32 { f32::from_bits(self.u() as u32) }
    fn v(&mut self) -> V3 { let (x, y, z) = (self.f(), self.f(), self.f()); V3::new(x, y, z) }
    fn q(&mut self) -> Quat { let (x, y, z, w) = (self.f(), self.f(), self.f(), self.f()); Quat { x, y, z, w } }
    fn points(&mut self) -> Vec<V3> { (0..self.u()).map(|_| self.v()).collect() }
    fn numbers(&mut self) -> Vec<u32> { (0..self.u()).map(|_| self.u() as u32).collect() }
    fn m3(&mut self) -> M3 { M3 { x: self.v(), y: self.v(), z: self.v() } }
    fn sheet(&mut self, w: &mut World) {
        let cloth = self.u() == 0;
        let (points, starts, corners) = (self.points(), self.numbers(), self.numbers());
        if cloth { w.drape(&Cloth { points, starts, corners, mass: self.f(), stretch: self.f(), fold: self.f(), air: self.f(), friction: self.f(), thick: self.f(), meets: self.u() == 1 }).unwrap(); }
        else { w.jelly(&Jelly { points, starts, corners, axes: self.m3(), mass: self.f(), firm: self.f(), damp: self.f(), friction: self.f(), thick: self.f(), cells: self.u() }).unwrap(); }
    }
    fn field(&mut self) -> Field { Field { kind: match self.u() { 0 => Blow::Wind, 1 => Blow::Whirl, _ => Blow::Force }, at: self.v(), way: self.v(), strength: self.f(), gusts: self.f(), grain: self.f(), reach: self.f(), width: self.f(), inward: self.f(), lift: self.f(), falls: self.f(), not: self.u().checked_sub(1) } }
    fn tris(&mut self) -> Vec<[V3; 3]> { (0..self.u()).map(|_| [self.v(), self.v(), self.v()]).collect() }
    fn spray(&mut self, w: &mut World, frames: usize) -> Vec<(M3, V3)> {
        let faces = self.tris();
        let mut s = Source { faces, count: self.u() as u32, first: self.f(), last: self.f(), life: self.f(), speed: self.f(), spread: self.f(), size: self.f(), vary: self.f(), weight: self.f(), air: self.f(), meets: match self.u() { 0 => Meets::Bounce, 1 => Meets::Stay, 2 => Meets::Vanish, _ => Meets::Pass }, bounce: self.f(), spin: self.f(), round: self.f(), seed: self.u() as u32, own: None, closed: false };
        s.own = self.u().checked_sub(1); s.closed = self.u() == 1;
        let on = self.u().checked_sub(1);
        let m = self.m3();
        w.spray(s, on, m, self.v());
        (0..frames).map(|_| (self.m3(), self.v())).collect()
    }
    fn tap(&mut self, w: &mut World, frames: usize) -> Vec<(M3, V3)> {
        let faces = self.tris();
        let pours = self.u() == 1;
        let l = (self.f(), self.f(), self.f());
        let l = Liquid { faces, pours: if pours { Some(l) } else { None }, part: self.u(), thick: self.f(), seed: self.u() as u32 };
        let size = self.f();
        let m = self.m3();
        w.pour_from(l, size, m, self.v());
        (0..frames).map(|_| (self.m3(), self.v())).collect()
    }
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
        for _ in 0..r.u() { r.sheet(&mut w); }
        for _ in 0..r.u() { let (s, on) = (r.u(), r.u()); let l = r.numbers(); w.hang(s, &l, on); }
        let many = r.u();
        let fields: Vec<Vec<Field>> = if many > 0 { (0..frames).map(|_| (0..many).map(|_| r.field()).collect()).collect() } else { Vec::new() };
        let grown: Vec<(usize, Vec<M3>)> = (0..r.u()).map(|_| (r.u(), (0..frames).map(|_| r.m3()).collect())).collect();
        let sprays: Vec<Vec<(M3, V3)>> = (0..r.u()).map(|_| r.spray(&mut w, frames)).collect();
        let taps: Vec<Vec<(M3, V3)>> = (0..r.u()).map(|_| r.tap(&mut w, frames)).collect();
        for (i, _, on) in carried.iter() { w.carry(*i); if *on > 0 { w.ride(*i, *on - 1); } }
        let joints: Vec<Option<usize>> = joints.into_iter().map(|j| w.join(j)).collect();
        w.anchor();
        for (i, v, s) in shoves.iter() { w.shove(*i, *v, *s); }
        let fills: Vec<String> = w.fill().into_iter().map(|f| f.map(|n| n.to_string()).unwrap_or("none".to_string())).collect();
        w.warm_up(&mut || true);
        let (mut out, mut took) = (String::new(), 0.0);
        for k in 0..frames {
            for (i, until, _) in carried.iter() { if *until == k { w.free(*i); } }
            for (i, _, when) in broken.iter() { if *when == k + 1 { w.burst(*i); } }
            let to: Vec<(usize, V3, Quat)> = led.iter().map(|l| (l.0, l.1[k].0, l.1[k].1)).collect();
            if many > 0 { w.blow(fields[k].clone()); }
            for (i, l) in sprays.iter().enumerate() { w.aim(i, l[k].0, l[k].1); }
            for (i, l) in taps.iter().enumerate() { w.aim_tap(i, l[k].0, l[k].1); }
            for (i, l) in grown.iter() { w.grow(*i, l[k]); }
            let t = std::time::Instant::now();
            w.go(1.0 / 24.0, &to);
            let skins: Vec<_> = (0..taps.len()).map(|i| w.skin(i)).collect();
            took += t.elapsed().as_secs_f64() * 1000.0;
            let mut l: Vec<String> = fills.clone();
            for (i, s) in skins.iter().enumerate() {
                let mut k = 14695981039346656037u64;
                for p in s.points.iter().chain(s.speeds.iter()) { for x in [p.x, p.y, p.z].iter() { k = (k ^ x.to_bits() as u64).wrapping_mul(1099511628211); } }
                for f in s.faces.iter() { for i in f.iter() { k = (k ^ *i as u64).wrapping_mul(1099511628211); } }
                l.push(format!("{} {} {} {}", w.drops(i), s.points.len(), s.faces.len(), k));
            }
            for i in 0..w.len() { let (p, q) = w.place(i); for f in [p.x, p.y, p.z, q.x, q.y, q.z, q.w].iter() { l.push(f.to_bits().to_string()); } l.push((w.rests(i) as u8).to_string()); }
            for j in joints.iter() { l.push(j.map(|j| w.is_broken(j) as u8 + 1).unwrap_or(0).to_string()); }
            for b in broken.iter() { for i in b.1.iter() { l.push((w.is_loose(*i) as u8).to_string()); } }
            for i in 0..w.sheets() { for p in w.surface(i) { for f in [p.x, p.y, p.z].iter() { l.push(f.to_bits().to_string()); } } l.push((w.lies_still(i) as u8).to_string()); }
            for i in 0..sprays.len() { for g in w.grains(i) { l.push(g.n.to_string()); for f in [g.at.x, g.at.y, g.at.z, g.v.x, g.v.y, g.v.z, g.turned, g.on.x, g.on.y, g.on.z].iter() { l.push(f.to_bits().to_string()); } } }
            l.push(w.touching().to_string());
            out += &l.join(" "); out.push('\n');
        }
        std::fs::write(p.with_extension("rattle"), format!("{:.0}\n{}", took, out)).unwrap();
    }
}
