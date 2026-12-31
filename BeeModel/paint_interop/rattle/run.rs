//! `IN.bee CASES OUT`: the same as `../src/run.blood`, by beemodelrt.
use bee_ops::{Model, Opened};
use bee_scene::{Brush, Camera, Seen, Skin, Stroke, Touch, Vec3};
fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mut m = Model::new();
    m.open(Opened::read(&std::fs::read(&args[1]).unwrap()).unwrap());
    let s = m.scene().clone();
    let mut out: Vec<u8> = Vec::new();
    for l in std::fs::read_to_string(&args[2]).unwrap().lines() {
        let v: Vec<f32> = l.split(' ').map(|w| f32::from_bits(w.parse().unwrap())).collect();
        let name = ["Mug", "Block", "Ball"][v[0] as usize];
        let id = *s.ids().iter().find(|i| s.get(**i).unwrap().name == name).unwrap();
        let brush = Brush { touch: if v[2] == 1.0 { Touch::Soften } else { Touch::Draw }, color: [v[3] as u8, v[4] as u8, v[5] as u8], radius: v[6], strength: v[7], hard: v[8] };
        let camera = Camera { yaw: v[9], pitch: v[10], distance: v[11], target: Vec3::new(v[12], v[13], v[14]), flat: v[15] == 1.0, ..Camera::new() };
        let line: Vec<(f32, f32)> = v[18..].chunks(2).map(|p| (p[0], p[1])).collect();
        let skin = Skin::of(&s, id).unwrap();
        let mut k = Stroke::on(brush, &skin);
        let mut now = skin.pictures[0].clone();
        let mut take = |k: &mut Stroke| for (_, new) in k.settle() { now = new; };
        if v[1] == 2.0 {
            k.fill(&skin, &(0..skin.faces()).map(|f| f % 5 < 2).collect::<Vec<bool>>());
            take(&mut k);
        } else {
            let seen = Seen::of(&s, &skin, &camera, (v[16], v[17]));
            let half = line.len() / 2;
            for part in [&line[..half + 1], &line[half..]] {
                if v[1] == 0.0 { k.along(&skin, &seen, part); } else { k.flat(0, part); }
                take(&mut k);
            }
        }
        for d in now.dots() { out.extend_from_slice(&d); }
    }
    std::fs::write(&args[3], out).unwrap();
}
