//! `CASES OUT`: the same as `../src/run.blood`, by beemodelrt.
use bee_ops::{Form, How, Model};
fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mut all: Vec<String> = Vec::new();
    for l in std::fs::read_to_string(&args[1]).unwrap().lines() {
        all.push("case".to_string());
        let mut m = Model::new();
        for o in ["select.all", "object.delete"] { let _ = m.run_text(o); }
        for o in l.split('|') {
            let o = if o.starts_with("@cut ") { let w: Vec<&str> = o.split(' ').collect(); format!("modifier.add name={} kind=Boolean object={} how={}", w[1], w[2], ["Difference", "Union", "Intersect"][w[3].parse::<usize>().unwrap()]) + &(if w.len() > 5 { format!(" round={} slant={}", w[4], w[5] == "1") } else { String::new() }) } else { o.to_string() };
            match m.run_text(&o) { Ok(said) => if o.starts_with("sketch.list") { all.push(format!("said {}", said.replace('\n', "; "))); }, Err(why) => all.push(format!("no {}", why)) }
        }
        m.work_out();
        let s = m.scene();
        for id in s.ids().iter() {
            let o = s.get(*id).unwrap();
            all.push(format!("object {}", o.name));
            if let Some(k) = o.sketch() { for p in k.points.iter() { all.push(format!("point {} {}", p[0], p[1])); } }
            all.push(format!("cut {}", s.said(*id).iter().map(|w| w.clone().unwrap_or("done".to_string())).collect::<Vec<String>>().join("; ")));
            let mesh = s.shown(*id);
            let mut starts = vec![0];
            for f in 0..mesh.count() { starts.push(starts[f] + mesh.face(f).len()); }
            let list = |l: Vec<String>| l.join(" ");
            all.push(format!("faces {} / {}", list(starts.iter().map(|v| v.to_string()).collect()), list((0..mesh.count()).flat_map(|f| mesh.face(f).to_vec()).map(|v| v.to_string()).collect())));
            all.push(format!("mesh {}", list(mesh.points().iter().map(|p| format!("{} {} {}", p.x, p.y, p.z)).collect())));
        }
        match m.snapshot().export(Form::Step, &How { round: 32.0, selected: false, y_up: false, scale: 1.0 }, "x") {
            Err(why) => all.push(format!("step {}", why)),
            Ok(x) => { all.push(format!("step {} {} {}", x.flat, x.open, x.rough)); for l in String::from_utf8(x.data).unwrap().lines() { if l.starts_with('#') { all.push(l.to_string()); } } }
        }
    }
    std::fs::write(&args[2], all.join("\n")).unwrap();
}
