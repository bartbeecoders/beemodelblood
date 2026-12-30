// The same as src/run.blood, with beemodelrt's readers.
use std::fmt::Write;
fn bits(out: &mut String, all: &[f32]) { for v in all { write!(out, " {}", v.to_bits()).unwrap(); } }
fn list<T: std::fmt::Display>(out: &mut String, name: &str, all: &[T]) { write!(out, "\n{name}").unwrap(); for v in all { write!(out, " {v}").unwrap(); } }
fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let mut names: Vec<String> = std::fs::read_dir(&args[0]).unwrap().map(|e| e.unwrap().file_name().into_string().unwrap()).collect();
    names.sort();
    let mut out = String::new();
    for n in names {
        let data = std::fs::read(format!("{}/{n}", args[0])).unwrap();
        writeln!(out, "== {n}").unwrap();
        if n.ends_with(".mtl") {
            let (all, pictures) = bee_exchange::colors(&data);
            for (n, p) in all {
                out.push_str(&n);
                bits(&mut out, &p.color.map(|v| v + 0.0));
                bits(&mut out, &[p.metallic.unwrap_or(-1.0), p.roughness.unwrap_or(-1.0), p.alpha]);
                bits(&mut out, &p.glow.map(|v| v + 0.0));
                out.push('\n');
            }
            // Ours keeps only whose they are, once.
            let mut whose: Vec<String> = pictures.into_iter().map(|p| p.0).collect();
            whose.dedup();
            writeln!(out, "pictures {}", whose.join("|")).unwrap();
            continue;
        }
        match if n.ends_with(".obj") { bee_exchange::read_obj(&data, "it") } else { bee_exchange::read_stl(&data, "it") } {
            Err(w) => writeln!(out, "no: {w}").unwrap(),
            Ok(f) => {
                writeln!(out, "libraries {}\nlost {}", f.libraries.join("|"), f.lost.join("|")).unwrap();
                for p in f.parts {
                    write!(out, "part {} {}\nmaterials {}\npoints", p.name, p.smooth, p.materials.join("|")).unwrap();
                    for q in &p.points { bits(&mut out, q); }
                    list(&mut out, "starts", &p.starts);
                    list(&mut out, "corners", &p.corners);
                    out.push_str("\nmap");
                    for q in &p.uv { bits(&mut out, q); }
                    list(&mut out, "slots", &p.slots);
                    list(&mut out, "flat", &p.flat);
                    out.push('\n');
                }
            }
        }
    }
    std::fs::write(&args[1], out).unwrap();
}
