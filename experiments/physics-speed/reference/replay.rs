//! One step of the real simulation, kept as it went into the two heaviest parts: finding where things touch, and the
//! solver. It is written to a file for the Blood program, and gone through again here for time.
use crate::touch::Work;
use crate::vector::V3;
use crate::wide::{Vel, Went, Wide};
use crate::world::{Body, Contact, Finds, Form, Mover, Soft, World};
use std::cell::RefCell;
use std::time::Instant;

#[derive(Default)]
pub struct Rec { pub(crate) bodies: Vec<Body>, pub(crate) pairs: Vec<(u32, u32, bool)>, pub(crate) these: Vec<usize>, pub(crate) old: Vec<Contact>, pub(crate) pull: f32, pub(crate) dt: f32,
    pub(crate) contacts: Vec<Contact>, pub(crate) movers: Vec<Mover>, pub(crate) h: f32, pub(crate) weak: Option<Soft>, pub(crate) firm: Option<Soft>, pub(crate) uneven: bool,
    pub(crate) vels: Vec<Vec<Vel>>, pub(crate) wents: Vec<Vec<Went>>, pub(crate) end: Vec<Vel>, pub(crate) full: bool }
thread_local! { static REC: RefCell<Option<Rec>> = RefCell::new(None); }
pub(crate) fn on<F: FnOnce(&mut Rec)>(f: F) { REC.with(|r| if let Some(r) = r.borrow_mut().as_mut() { if !r.full { f(r); } }); }
/// From now on, the next step is kept.
pub fn start() { REC.with(|r| *r.borrow_mut() = Some(Rec::default())); }
pub fn stop() -> Option<Rec> { REC.with(|r| r.borrow_mut().take()).filter(|r| r.full) }

struct Sum(u64);
impl Sum {
    fn u(&mut self, k: u32) { self.0 = (self.0 ^ k as u64).wrapping_mul(0x100000001b3); }
    fn f(&mut self, k: f32) { self.u(k.to_bits()); }
    fn v(&mut self, k: V3) { self.f(k.x); self.f(k.y); self.f(k.z); }
}
fn words(c: &Contact, s: &mut dyn FnMut(u32)) {
    s(c.a); s(c.b);
    for v in [c.n, c.ra, c.rb] { for k in [v.x, v.y, v.z] { s(k.to_bits()); } }
    for k in [c.mass, c.gap, c.push, c.most, c.slop] { s(k.to_bits()); }
    s(c.firm as u32);
    for v in [c.t, c.s] { for k in [v.x, v.y, v.z] { s(k.to_bits()); } }
    for k in [c.slide[0], c.slide[1], c.slide[2], c.slide[3], c.rub[0], c.rub[1], c.friction, c.local.x, c.local.y, c.local.z, c.base, c.speed, c.bounce] { s(k.to_bits()); }
}
fn sum_contacts(l: &[Contact]) -> u64 { let mut s = Sum(0xcbf29ce484222325); for c in l { words(c, &mut |k| s.u(k)); } s.0 }
fn sum_vels(l: &[Vel]) -> u64 { let mut s = Sum(0xcbf29ce484222325); for v in l { s.v(v.v()); s.v(v.w()); } s.0 }
fn med(mut l: Vec<f64>) -> (f64, f64) { l.sort_by(|a, b| a.total_cmp(b)); (l[0], l[l.len() / 2]) }

impl Rec {
    /// Pairs of balls and hulls only: ground made of triangles is not a part of the experiment.
    fn plain(&self) -> Vec<usize> { self.these.iter().copied().filter(|k| { let p = self.pairs[*k]; [p.0, p.1].iter().all(|i| matches!(self.bodies[*i as usize].parts[0].form, Form::Ball(..) | Form::Hull(_))) }).collect() }
    pub fn write(&self, to: &str) {
        let mut o: Vec<u32> = Vec::new();
        let these = self.plain();
        o.extend([0x42454531, self.bodies.len() as u32, these.len() as u32, self.old.len() as u32, self.contacts.len() as u32, self.vels.len() as u32, self.wents.len() as u32, self.uneven as u32]);
        o.extend([self.pull, self.dt, self.h].map(f32::to_bits));
        for s in [self.weak.unwrap(), self.firm.unwrap()] { o.extend([s.rate, s.mass, s.keep].map(f32::to_bits)); }
        for b in self.bodies.iter() {
            o.extend([b.x.x, b.x.y, b.x.z, b.q.x, b.q.y, b.q.z, b.q.w, b.v.x, b.v.y, b.v.z, b.w.x, b.w.y, b.w.z, b.radius, b.least, b.friction, b.bounce].map(f32::to_bits));
            o.extend([b.moves() as u32, b.awake as u32]);
            match &b.parts[0].form {
                Form::Ball(_, r) => o.extend([0, r.to_bits()]),
                Form::Hull(h) => {
                    o.extend([1, h.points.len() as u32, h.faces.len() as u32, h.corners.len() as u32, h.edges.len() as u32]);
                    for p in h.points.iter() { o.extend([p.x, p.y, p.z].map(f32::to_bits)); }
                    for f in h.faces.iter() { o.extend([f.normal.x, f.normal.y, f.normal.z, f.far].map(f32::to_bits)); o.extend([f.first, f.many]); }
                    o.extend(h.corners.iter());
                    for e in h.edges.iter() { o.extend([e.a, e.b, e.left, e.right]); }
                    // As it was turned last: what rests was not turned again since it went to rest.
                    let t = &b.parts[0].turned;
                    for p in t.points.iter().chain(t.normals.iter()).chain([t.bounds.low, t.bounds.high].iter()) { o.extend([p.x, p.y, p.z].map(f32::to_bits)); }
                }
                _ => o.push(2),
            }
        }
        for k in these.iter() { let p = self.pairs[*k]; o.extend([p.0, p.1]); }
        for l in [&self.old, &self.contacts] { for c in l.iter() { words(c, &mut |k| o.push(k)); } }
        for m in self.movers.iter() { o.push(m.light.to_bits()); for v in [m.now.x, m.now.y, m.now.z] { o.extend([v.x, v.y, v.z].map(f32::to_bits)); } }
        for l in self.vels.iter() { for v in l.iter() { let (a, b) = (v.v(), v.w()); o.extend([a.x, a.y, a.z, b.x, b.y, b.z].map(f32::to_bits)); } }
        for l in self.wents.iter() { for w in l.iter() { let (g, t) = (w.gone(), w.twist()); for v in [g, t.x, t.y, t.z] { o.extend([v.x, v.y, v.z].map(f32::to_bits)); } } }
        std::fs::write(to, o.iter().flat_map(|k| k.to_le_bytes()).collect::<Vec<u8>>()).unwrap();
    }
    /// Finds where they touch, with so many hands. Gives least and middle of the times in ms, and what came out as a number.
    pub fn touch(&self, hands: usize, reps: usize) -> (f64, f64, u64, usize) {
        let these = self.plain();
        let mut times = Vec::new();
        let (mut sum, mut many) = (0, 0);
        if hands == 1 {
            let (mut w, mut one, mut olds, mut made, mut flags) = (Work::new(), Vec::new(), Vec::new(), Vec::new(), Vec::new());
            for _ in 0..reps { let t = Instant::now(); made.clear(); flags.clear(); World::make(&self.bodies, &self.pairs, &these, self.pull, self.dt, &mut w, &mut one, &self.old, &mut olds, &mut made, &mut flags); times.push(t.elapsed().as_secs_f64() * 1e3); }
            if let Ok(to) = std::env::var("MADE") { let mut o: Vec<u8> = Vec::new(); for c in made.iter() { words(c, &mut |k| o.extend(k.to_le_bytes())); } std::fs::write(to, o).unwrap(); }
            sum = sum_contacts(&made); many = made.len(); for f in flags { sum = (sum ^ f as u64).wrapping_mul(0x100000001b3); }
        } else {
            let mut w = World::new(V3::new(0.0, 0.0, -self.pull)); w.bodies = self.bodies.clone(); w.hands(hands);
            let (mut finds, mut pairs, mut old) = (Finds::new(), self.pairs.clone(), self.old.clone());
            for _ in 0..reps { let t = Instant::now(); let made = w.touches(&mut pairs, &these, self.dt, &mut finds, &mut old, true); times.push(t.elapsed().as_secs_f64() * 1e3); if !made { return (0.0, 0.0, 0, 0); } }
            sum = sum_contacts(&finds.made); many = finds.made.len(); for f in finds.flags.iter() { sum = (sum ^ *f as u64).wrapping_mul(0x100000001b3); }
        }
        let (a, b) = med(times);
        (a, b, sum, many)
    }
    /// As in the program: contacts by so many hands, then the solver by one, and again. Times of the finding alone, and of both.
    pub fn both(&self, hands: usize, reps: usize) -> (f64, f64, f64, f64) {
        let these = self.plain();
        let mut w = World::new(V3::new(0.0, 0.0, -self.pull)); w.bodies = self.bodies.clone(); w.hands(hands); w.movers = self.movers.clone(); w.uneven = self.uneven;
        let (mut finds, mut pairs, mut old) = (Finds::new(), self.pairs.clone(), self.old.clone());
        let (mut a, mut b) = (Vec::new(), Vec::new());
        for _ in 0..reps {
            w.contacts.clone_from(&self.contacts); w.vels.clone_from(&self.vels[0]); w.wents.clone_from(&self.wents[0]);
            let t = Instant::now();
            w.touches(&mut pairs, &these, self.dt, &mut finds, &mut old, true);
            a.push(t.elapsed().as_secs_f64() * 1e3);
            self.passes(&mut w, true);
            b.push(t.elapsed().as_secs_f64() * 1e3);
        }
        let ((a, b), (c, d)) = (med(a), med(b));
        (a, b, c, d)
    }
    fn passes(&self, w: &mut World, lots: bool) {
        let how = Some((self.weak.unwrap(), self.firm.unwrap()));
        if lots { w.wide.lay(&mut w.contacts, &w.movers, self.h, how.unwrap().0, how.unwrap().1); }
        for part in 0..self.vels.len() / 2 {
            w.vels.copy_from_slice(&self.vels[part * 2]);
            if lots { w.wide.warm(&mut w.vels); } else { w.warm(); }
            w.solve(self.h, how, part % 2 == 1, part == 0, lots);
            w.vels.copy_from_slice(&self.vels[part * 2 + 1]);
            w.wents.copy_from_slice(&self.wents[part + 1]);
            w.solve(self.h, None, part % 2 == 0, true, lots);
        }
        if lots { w.wide.tell(&mut w.contacts); }
    }
    /// All passes of the solver over the step, in lots or one by one: laying the lots, and then the passes.
    pub fn solve(&self, lots: bool, reps: usize) -> (f64, f64, f64, f64, u64, bool) {
        let (mut lay, mut all) = (Vec::new(), Vec::new());
        let mut w = World::new(V3::ZERO);
        w.movers = self.movers.clone(); w.uneven = self.uneven;
        let how = Some((self.weak.unwrap(), self.firm.unwrap()));
        let mut contacts = self.contacts.clone();
        for _ in 0..reps {
            w.contacts.clone_from(&self.contacts); w.vels.clone_from(&self.vels[0]); w.wents.clone_from(&self.wents[0]);
            if !lots { crate::world::weigh_for(&mut w, &self.movers); }
            let t = Instant::now();
            if lots { w.wide.lay(&mut w.contacts, &w.movers, self.h, how.unwrap().0, how.unwrap().1); }
            lay.push(t.elapsed().as_secs_f64() * 1e3);
            let t = Instant::now();
            for part in 0..self.vels.len() / 2 {
                w.vels.copy_from_slice(&self.vels[part * 2]);
                if lots { w.wide.warm(&mut w.vels); } else { w.warm(); }
                w.solve(self.h, how, part % 2 == 1, part == 0, lots);
                w.vels.copy_from_slice(&self.vels[part * 2 + 1]);
                w.wents.copy_from_slice(&self.wents[part + 1]);
                w.solve(self.h, None, part % 2 == 0, true, lots);
            }
            if lots { w.wide.tell(&mut w.contacts); }
            all.push(t.elapsed().as_secs_f64() * 1e3);
            contacts.clone_from(&w.contacts);
        }
        let mut s = Sum(sum_vels(&w.vels));
        for c in contacts.iter() { if c.mass != 0.0 { for k in [c.push, c.most, c.rub[0], c.rub[1]] { s.f(k); } } }
        let ((a, b), (c, d)) = (med(lay), med(all));
        (a, b, c, d, s.0, sum_vels(&w.vels) == sum_vels(&self.end))
    }
    pub fn sizes(&self) -> (usize, usize, usize) { (self.bodies.len(), self.plain().len(), self.contacts.len()) }
}

