// Put after the scenes of beemodelrt's BeeModel/physbench/src/main.rt by build.sh.
fn main() {
    let dir = std::env::args().nth(1).unwrap_or("rec".into());
    let reps: usize = std::env::args().nth(2).and_then(|k| k.parse().ok()).unwrap_or(200);
    let write = std::env::args().nth(3).is_some();
    let cases: Vec<(&str, usize, Box<dyn Fn() -> World>)> = vec![("heap500", 60, Box::new(|| heap(500))), ("heap2000", 60, Box::new(|| heap(2000))), ("heap2000", 200, Box::new(|| heap(2000))), ("pen600", 60, Box::new(|| pen(600))), ("pyramid465", 80, Box::new(|| pyramid(30)))];
    let only = std::env::var("ONLY").ok();
    for (name, frame, make) in cases.iter() {
        if only.as_ref().map(|o| *o != format!("{name}-{frame}")) == Some(true) { continue; }
        let mut w = make();
        for _ in 0..*frame { w.go(1.0 / 24.0, &[]); }
        bee_physics::replay::start();
        w.go(1.0 / 24.0, &[]);
        let r = match bee_physics::replay::stop() { Some(r) => r, None => { println!("{name}@{frame}: rests"); continue; } };
        if write { r.write(&format!("{dir}/{name}-{frame}.step")); }
        let (b, p, c) = r.sizes();
        println!("{name}-{frame}: {b} things, {p} pairs, {c} contacts");
        for h in [1usize, 2, 4] { let (a, m, s, n) = r.touch(h, reps); println!("  touch  hands {h}: best {a:.3} median {m:.3} ms  {n} contacts  {s:016x}"); }
        for h in [2usize, 4] { let (a, b, c, d) = r.both(h, reps); println!("  step   hands {h}: touch best {a:.3} median {b:.3}, touch and solve best {c:.3} median {d:.3} ms"); }
        for lots in [true, false] { let (a, b, c, d, s, same) = r.solve(lots, reps); println!("  solve  {}: lay best {a:.3} median {b:.3}, passes best {c:.3} median {d:.3} ms  {s:016x} as the engine: {same}", if lots { "lots" } else { "one by one" }); }
    }
}
