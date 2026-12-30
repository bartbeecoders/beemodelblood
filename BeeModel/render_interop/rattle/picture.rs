//! `IN.bee OUT.ppm [THREADS]`: the same as `../src/picture.blood`, by the renderer of beemodelrt.
use bee_ops::{Model, Opened};
fn no() {}
fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mut m = Model::new();
    m.open(Opened::read(&std::fs::read(&args[1]).unwrap()).unwrap());
    let scene = m.scene().clone();
    let set = scene.setup().clone();
    let t = std::time::Instant::now();
    let made = bee_render::Making::start(scene, bee_scene::Camera::new(), false, 0, bee_scene::Finer::new(), no);
    while !made.is_over() { std::thread::sleep(std::time::Duration::from_millis(1)); }
    let took = t.elapsed().as_secs_f32();
    let p = made.film().develop(&set.tone, set.denoise);
    let mut out = format!("P6\n{} {}\n255\n", p.w, p.h).into_bytes();
    out.extend_from_slice(&p.rgb);
    std::fs::write(&args[2], out).unwrap();
    eprintln!("{:.2} s", took);
}
