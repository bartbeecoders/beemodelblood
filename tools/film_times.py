#!/usr/bin/env python3
"""What a film waits for: reads what BEE_TIMES=1 wrote to stderr while BeeModel made one, and says how long each step takes a frame.
    BEE_TIMES=1 build/beemodel fur --do "run render.film path=/tmp/f.mp4 end=40 quality=Final device=GPU replace=true" 2>times; tools/film_times.py times
The graphics card and the processor work side by side: the slower of the two says how long a frame takes. The first two frames don't
count: there the card gets all of the scene."""
import re, sys
from collections import defaultdict

CARD = {4: "rays, and taking out the grain", 9: "no picture on the card: getting the next one there"}
WORK = {1: "the scene goes to the frame", 2: "letters, fur and blur of it", 3: "waits for the card", 6: "takes the picture", 7: "develops it", 8: "writes it"}
marks = [(int(a), float(b)) for a, b in re.findall(r"^@(\d+) ([\d.]+)$", open(sys.argv[1], errors="ignore").read(), re.M)]
done = [t for k, t in marks if k == 8]
if len(done) < 5: sys.exit("too few frames")
first, last, n = done[1], done[-2], len(done) - 3
print(f"{(last - first) / n:.1f} ms a frame, of {n} frames")
for title, names in (("The card", CARD), ("The processor", WORK)):
    own = [(k, t) for k, t in marks if k in names]
    took = defaultdict(float)
    for (k, a), (_, b) in zip(own, own[1:]): took[k] += max(0.0, min(b, last) - max(a, first))
    print(title)
    for k in names: print(f"  {names[k]:52}{took[k] / n:8.1f}")
