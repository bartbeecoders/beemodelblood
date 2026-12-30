# Is Blood fast enough for BeeModel's physics?

An experiment of 30 December 2026, not a part of the program. **Answer: yes.** With the same results to the last bit, Blood takes about 1.2 times as long as the reference for the parts that were ported, and its threads fit.

The reference is **not Rattle**. It is beemodelrt's own Rattle source, built by rustc: Rattle has no download, and its README asks for 32 GiB of memory and four to six hours on 12 cores to build it; this machine has 4 cores and 15 GiB. How Blood compares with Rattle itself is not measured.

## What was measured

Five steps of the real simulation (beemodelrt, commit a4b5208) were recorded as they went into its two heaviest parts, and gone through again by both programs:

- **Contacts**: where balls and hulls touch, by 1, 2 and 4 threads (`touch.rt`, `World::make`).
- **Solver**: pushing apart and holding against sliding, one contact at a time (`world.rt`) and in lots of eight and four (`wide.rt`).

Not ported: ground made of triangles, the grid of pairs, moving, going to rest, joints, cloth and liquid.

## Numbers

Milliseconds for one step with 4 threads, contacts and solver together; the middle of 5 rounds, each the middle of 60 runs.

| Step | Reference | Blood | Blood takes |
|---|---|---|---|
| heap of 500, frame 60 | 0.95 | 1.13 | 1.19× |
| heap of 2000, frame 60 | 5.85 | 7.09 | 1.21× |
| heap of 2000, frame 200 | 4.04 | 4.79 | 1.19× |
| pen of 600, frame 60 | 1.76 | 2.29 | 1.30× |
| pyramid of 465, frame 80 | 2.45 | 2.92 | 1.19× |

| Part (geometric mean of the five) | Blood takes |
|---|---|
| Contacts, 1 thread | 1.36× |
| Contacts, 4 threads, within a step | 1.35× |
| Making the lots | 1.38× |
| Solver, in lots | 1.12× |
| Solver, one contact at a time | 0.80× |

All of them, with the spread between rounds: [result.txt](result.txt). The Blood code is a first, straight port.

## How

- Intel Xeon at 2.3 GHz, 4 virtual cores, Linux. The two programs ran turn about, with nothing else.
- Blood 0.0.27, `--opt 3`. rustc 1.100.1, `opt-level=3`, with beemodelrt's own `std::simd` file. Both for x86-64-v3 (AVX2). `--lto thin` made Blood slower.
- Each result is made into one number from its bits. All ten are the same in both programs and with 1, 2 and 4 threads, and the solver's speeds are those that the engine had.

## Threads

- One call, `std.tasks.par_for_chunks_mut`, does what `hands.rt` needs 152 lines for. Its threads are kept, whoever is free takes the next lot, and the workers read the caller's data in place.
- With 4 threads, contacts of the heap of 2000 (frame 60) take 1.68 ms and not 3.99: 2.4 times as fast. The reference gets 2.9 times.
- A worker that wrote to a list shared by all was refused by the compiler (`worker_violation`).
- More than 4 threads were not tried.

## What to know before porting

- Blood has no generics over the number of lanes and no macros: `gen.py` writes the lots of eight and of four from one text.
- It has no shuffles for floats, so things are fetched into lanes number by number.
- Blood is an early pre-alpha, and most releases break something: keep the version pinned.

## Again

```sh
./build.sh PATH/TO/beemodelrt   # both programs, and the recorded steps, in out/
./measure.py                    # about two minutes; stops if any result differs
```
