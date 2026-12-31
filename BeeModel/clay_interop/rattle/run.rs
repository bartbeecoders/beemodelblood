//! `IN.bee CASES OUT`: the same as `../src/run.blood`, by beemodelrt.
use bee_ops::{Model, Opened};
use bee_scene::{Camera, Vec3};
fn main() {
    let args: Vec<String> = std::env::args().collect();
    let data = std::fs::read(&args[1]).unwrap();
    let mut all = String::new();
    for l in std::fs::read_to_string(&args[2]).unwrap().lines() {
        let mut m = Model::new();
        m.open(Opened::read(&data).unwrap());
        let mut out: Vec<String> = Vec::new();
        let mut steps = l.split('|');
        let name = steps.next().unwrap();
        for o in steps {
            if !o.starts_with('@') { if m.run_text(o).is_err() { out.push("no".to_string()); } continue; }
            let w: Vec<&str> = o.split(' ').collect();
            let v: Vec<f32> = w[1..].iter().map(|t| t.parse().unwrap()).collect();
            match w[0] {
                "@camera" => { m.eye.camera = Camera { yaw: v[0], pitch: v[1], distance: v[2], target: Vec3::new(v[3], v[4], v[5]), flat: v[6] == 1.0, ..Camera::new() }; m.size = (800.0, 600.0); }
                "@press" => { m.pointer = (v[0], v[1]); if m.sculpt_start(v[2] == 1.0, v[3] == 1.0).is_err() { out.push("missed".to_string()); } }
                "@to" => { m.sculpt_to((v[0], v[1])); m.sculpt_now(); }
                "@weigh" => { m.pointer = (v[0], v[1]); if m.weigh_start(v[2] == 1.0, v[3] == 1.0).is_err() { out.push("missed".to_string()); } }
                "@weigh_to" => { m.weigh_to((v[0], v[1])); m.weigh_now(); }
                _ => { m.sculpt_end(); m.weigh_end(); }
            }
        }
        let s = m.scene();
        let id = *s.ids().iter().find(|i| s.get(**i).unwrap().name == name).unwrap();
        let o = s.get(id).unwrap();
        let mesh = s.mesh(o);
        out.push("@".to_string());
        for p in mesh.points() { for v in [p.x, p.y, p.z] { out.push(v.to_bits().to_string()); } }
        out.push("@".to_string());
        let mut at = 0;
        out.push("0".to_string());
        for f in 0..mesh.count() { at += mesh.face(f).len(); out.push(at.to_string()); }
        for f in 0..mesh.count() { for c in mesh.face(f) { out.push(c.to_string()); } }
        out.push("@".to_string());
        if s.is_pulled(id) { for l in mesh.pulls().unwrap() {
            for p in l.iter() { if p.1 > 0.0 { if let Some(Some(b)) = o.pullers.get(p.0 as usize) { out.push(s.get(*b).unwrap().name.clone()); out.push(p.1.to_bits().to_string()); } } }
            out.push(";".to_string());
        } }
        all.push_str(&out.join(" "));
        all.push('\n');
    }
    std::fs::write(&args[3], all).unwrap();
}
