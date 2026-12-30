//! What `convert.blood` does, with the Rattle version's own reader and writer; and `make`, which fills a folder
//! with files to try both on. `tools/test_files.sh` builds it.
use std::{env, fs, path::Path};

fn convert(from: &Path, to: &Path) {
    for e in fs::read_dir(from).unwrap() {
        let e = e.unwrap();
        let name = e.file_name().into_string().unwrap();
        let said = match bee_files::read(&fs::read(e.path()).unwrap()) {
            Ok(f) => { fs::write(to.join(&name), bee_files::write(&f)).unwrap(); format!("old {}\n{}\n", f.old, f.lost.join("\n")) }
            Err(w) => format!("{}\n", w.says()),
        };
        fs::write(to.join(name + ".txt"), said).unwrap();
    }
}

/// Every whole file of a folder, `n` times with a few bytes changed; the ones of version 3 with a sum that is right again,
/// or none of them would be read.
fn make(from: &Path, to: &Path, n: usize) {
    let mut seed = 77u32;
    let mut any = |n: usize| { seed = seed.wrapping_mul(1664525).wrapping_add(1013904223); (seed >> 8) as usize % n };
    let mut names: Vec<_> = fs::read_dir(from).unwrap().map(|e| e.unwrap().path()).collect();
    names.sort();
    for path in names {
        let whole = fs::read(&path).unwrap();
        let name = path.file_name().unwrap().to_str().unwrap();
        if whole.len() < 40 { continue; }
        let new = bee_files::version(&whole) == Some(3);
        for i in 0..n {
            let mut d = whole.clone();
            if i % 8 == 7 { d.truncate(any(whole.len())); fs::write(to.join(format!("{i}-{name}")), d).unwrap(); continue; }
            for _ in 0..1 + any(4) {
                // The parts of objects are at the end and small: half of the changes go there.
                let at = if any(2) == 0 { any(d.len()) } else { let k = d.len().min(3000); d.len() - 1 - any(k) };
                match any(4) {
                    0 => d[at] = any(256) as u8,
                    1 => d[at] ^= 1 << any(8),
                    2 => { let v = [0u32, 1, 0xffff_ffff, 0x7fff_ffff, 0x7fc0_0000][any(5)].to_le_bytes(); for k in 0..4 { if let Some(b) = d.get_mut(at / 4 * 4 + k) { *b = v[k]; } } }
                    _ => { let other = any(d.len()); d.swap(at, other); }
                }
            }
            if new { let n = d.len(); let s = bee_files::sum(&d[..n - 24]).to_le_bytes(); d[n - 8..].copy_from_slice(&s); }
            fs::write(to.join(format!("{i}-{name}")), d).unwrap();
        }
    }
}

fn main() {
    let a: Vec<String> = env::args().collect();
    match a.iter().map(|s| s.as_str()).collect::<Vec<_>>()[1..] {
        ["convert", from, to] => convert(Path::new(from), Path::new(to)),
        ["make", from, to, n] => make(Path::new(from), Path::new(to), n.parse().unwrap()),
        _ => { eprintln!("usage: convert IN OUT | make IN OUT N"); std::process::exit(2) }
    }
}
