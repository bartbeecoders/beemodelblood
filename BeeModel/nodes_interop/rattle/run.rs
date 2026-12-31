//! `run IN OUT`: the same as `../src/run.blood`, by beemodelrt.
use bee_scene::{Net, Point, Vec3};
const PLACES: usize = 6;
const PARTS: usize = 31;
fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mut spent = std::time::Duration::ZERO;
    let mut out = Vec::new();
    for l in std::fs::read_to_string(&args[2]).unwrap().lines() {
        let w: Vec<u32> = l.split(' ').map(|w| w.parse().unwrap()).collect();
        let end = 1 + w[0] as usize;
        let n = match Net::of_words(&w[1..end], &[]) { Some(n) => n, None => { out.push("refused".to_string()); continue; } };
        let t = match n.tape() { Ok(t) => t, Err(_) => { out.push("too much".to_string()); continue; } };
        let mut s: Vec<String> = t.code.iter().chain(t.outs.iter()).map(|x| x.to_string()).collect();
        for v in t.numbers.iter() { for x in v { s.push(x.to_bits().to_string()); } }
        s.push("|".to_string());
        for k in 0..PLACES {
            let f = |i: usize| f32::from_bits(w[end + k * PARTS + i]);
            let v = |i: usize| Vec3::new(f(i), f(i + 1), f(i + 2));
            let p = Point { own: v(0), whole: v(3), map: [f(6), f(7)], normal: v(8), flat: v(11), size: v(14), part: v(17), long: v(20), lean: [v(23), v(26)], wide: f(29), blur: f(30) };
            let began = std::time::Instant::now();
            let r = t.run(&p);
            spent += began.elapsed();
            let b = r.normal.unwrap_or(Vec3::new(9.0, 9.0, 9.0));
            for x in [r.color[0], r.color[1], r.color[2], r.metallic, r.roughness, b.x, b.y, b.z] { s.push(x.to_bits().to_string()); }
        }
        out.push(s.join(" "));
    }
    std::fs::write(&args[3], out.join("\n")).unwrap();
    eprintln!("{} µs", spent.as_micros());
}
