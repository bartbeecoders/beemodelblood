
/// As `halve` in Blood's clay.blood: Rust's own leaves points of one height in another order, which adds them up in another order.
fn halve(l: &mut [u32], half: usize, key: &dyn Fn(u32) -> f32) {
    let (mut low, mut high, want) = (0i64, l.len() as i64 - 1, half as i64);
    while low < high {
        let (a, b, c) = (key(l[low as usize]), key(l[((low + high) / 2) as usize]), key(l[high as usize]));
        let p = a.min(b).max(a.max(b).min(c));
        let (mut i, mut j) = (low, high);
        while i <= j {
            while key(l[i as usize]) < p { i += 1; }
            while p < key(l[j as usize]) { j -= 1; }
            if i <= j { l.swap(i as usize, j as usize); i += 1; j -= 1; }
        }
        if want <= j { high = j; } else if want >= i { low = i; } else { return; }
    }
}
