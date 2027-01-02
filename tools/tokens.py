"""How much an AI reads and writes for ten fixed jobs at an open BeeModel window: what it is told before it begins, its calls, and the answers.

python3 -I tokens.py BEEMODEL [--before] [JOB...]     `--before`: as it had to go about them up to version 0.47, for a comparison.

The jobs are fixed calls, and no AI takes part: so the same version always gives the same. Tokens are estimated by the letters, as nobody but the maker
of a model can count them; a picture is its width times its height, divided by 750. Without `--before` it fails if a job has become larger than it
was when its number in MOST was written down: make it smaller again, or write down why it is worth that."""
import base64, concurrent.futures, json, math, os, re, struct, subprocess, sys, tempfile, time

# A little more than each takes now, without what is told first: that has a limit of its own, with room for some new commands.
# 0.67.0: 200 more for the tool "library", without which it would build what the library or the net has.
TOLD = 5800
MOST = {"table": 2050, "six chairs": 3050, "five mistakes": 2700, "lid": 1850, "crates": 2500, "colour": 1000, "tablecloth": 2900, "door": 950, "film": 5000, "tree": 950}


def tokens(text):
    n = 0
    for w in re.findall(r"[^\W\d_]+|\d+|[^\w\s]+|_|\n", text):
        n += (len(w) + 5) // 6 if w[0].isalpha() else (len(w) + 2) // 3 if w[0].isdigit() else (len(w) + 1) // 2
    return n


def change(step, *commands, **more):
    return "change", {"step": step, "commands": list(commands), **more}


def do(what, on=None, **given):
    return {"do": what, **({"on": [on] if isinstance(on, str) else on} if on else {}), **given}


def box(name, at, size, **more):
    return do("object.add", kind="Cube", name=name, at=at, size=size, **more)


def read(*names):
    return "commands", {"names": list(names)}


def picture(**given):
    return "picture", given


def look(**given):
    return "look", given


# A table, with a picture to see whether it is one.
legs = [box(f"Leg {k + 1}", [x, y, 0.355], [0.06, 0.06, 0.71], group="Table") for k, (x, y) in enumerate([(-0.7, -0.35), (0.7, -0.35), (-0.7, 0.35), (0.7, 0.35)])]
table = [box("Table top", [0, 0, 0.73], [1.6, 0.9, 0.04], group="Table"), *legs]


# Chairs, each a seat, a back and a leg, in six sizes.
def chair(n, x, h):
    return [box(f"Seat {n}", [x, 0, h], [0.4, 0.4, 0.04], group=f"Chair {n}"), box(f"Back {n}", [x, 0.19, h * 1.5], [0.4, 0.02, h], group=f"Chair {n}"), box(f"Foot {n}", [x, 0, h / 2], [0.08, 0.08, h], group=f"Chair {n}")]


heights = [0.3, 0.36, 0.42, 0.48, 0.54, 0.6]
chairs = [c for k, h in enumerate(heights) for c in chair(k + 1, round(k * 0.7 + 0.7, 2), h)]
any_chair = [box("Seat $i", ["$i*0.7", 0, "$h"], [0.4, 0.4, 0.04], group="Chair $i"), box("Back $i", ["$i*0.7", 0.19, "$h*1.5"], [0.4, 0.02, "$h"], group="Chair $i"), box("Foot $i", ["$i*0.7", 0, "$h/2"], [0.08, 0.08, "$h"], group="Chair $i")]

# A shelf with five mistakes, which are put right one after the other, or all at once.
shelf = [box("Side left", [-0.5, 0, 0.9], [0.03, 0.3, 1.8]), box("Side right", [0.5, 0, 0.9], [0.03, 0.3, 1.8]), *[box(f"Board {k + 1}", [0, 0, 0.1 + k * 0.4], [0.97, 0.3, 0.02]) for k in range(5)], do("object.set", ["Side left", "Side right"], color=[0.4, 0.25, 0.1]), do("object.group", ["Side left", "Side right", *[f"Board {k + 1}" for k in range(5)]], name="Shelf")]
wrong = {0: box("Side left", [-0.5, 0, 0.9], [0.03, 0.3, 1.8]) | {"kind": "Box"}, 2: {**{k: v for k, v in shelf[2].items() if k != "at"}, "position": shelf[2]["at"]}, 4: shelf[4] | {"size": 0.97}, 7: {"do": "object.color", "on": ["Side left", "Side right"], "color": [0.4, 0.25, 0.1]}, 8: shelf[8] | {"on": ["Side left", "Side rigth"]}}
mended = [[wrong[i] if i in wrong and i not in done else c for i, c in enumerate(shelf)] for done in [set(sorted(wrong)[:n]) for n in range(len(wrong) + 1)]]

# A box with a lid that a motor opens by 100 degrees, and the proof of that.
lid = [box("Box", [0, 0, 0.25], [1, 0.6, 0.5]), do("physics.add", kind="Passive"), box("Lid", [0, 0, 0.53], [1, 0.6, 0.04]), do("joint.add", name="Lid", to="Box", kind="Hinge", at=[0, 0.3, 0.51], axis=[-1, 0, 0], low=0, high=100, speed=90, force=200)]

floor = [box("Floor", [0, 0, -0.1], [8, 8, 0.2]), do("physics.add", kind="Passive")]
crates = [*floor, *[c for k in range(5) for c in (box(f"Crate {k + 1}", [k * 0.3 - 0.6, 0, 1 + k * 0.8], [0.5, 0.5, 0.5]), do("physics.add", kind="Active"))]]
cloth = [*table, do("physics.add", ["Table"], kind="Passive"), do("object.add", kind="Plane", name="Cloth", at=[0, 0, 0.8], size=[2, 1.3, 1]), do("physics.cloth")]
door = [box("Door", [0.45, 0, 1], [0.9, 0.04, 2]), box("Cupboard", [1.2, 0.7, 0.9], [0.8, 0.5, 1.8])]


# The door, by sines and cosines, as it had to be turned before.
def opened(d):
    a = math.radians(d)
    return do("object.set", "Door", at=[round(0.45 * math.cos(a), 4), round(0.45 * math.sin(a), 4), 1], turn=[0, 0, d])


film = [do("film.set", title="Hello", story="Mia waves at Tom."), do("set.add", like="Kitchen", name="Kitchen"), do("character.add", like="Mika", name="Mia", at=[-0.6, 0, 0]), do("character.add", like="Otto", name="Tom", at=[0.6, 0, 0]), do("shot.add", name="Hello", start=1, end=72, set="Kitchen", who="Mia, Tom", lines="Mia: Hello, Tom!"), do("action.add", who="Mia", act="Wave", start=10), do("shot.camera", name="Hello", view="Together", who="Mia, Tom")]
basics = ["object.add", "object.set", "object.group"]

# Each: as it was done before, and as it is done now.
JOBS = {
    "table": ([read(*basics), change("Table", *table), picture(of=["Table"], **{"from": "corner"})], [read(*basics), change("Table", *table, picture="corner")]),
    "six chairs": ([read(*basics), change("Chairs", *chairs), picture(**{"from": "corner"})], [read(*basics), change("Chairs", *any_chair, each=[{"h": h} for h in heights], picture="corner")]),
    "five mistakes": ([read(*basics), *[change("Shelf", *m) for m in mended]], [read(*basics), change("Shelf", *mended[0]), change("Shelf", *shelf)]),
    "lid": ([read("object.add", "physics.add", "joint.add"), change("Lid", *lid), *[picture(frame=f, of=["Box", "Lid"], **{"from": "right"}) for f in (12, 24, 40, 100)]], [read("physics", "object.add", "physics.add", "joint.add"), change("Lid", *lid, happened=True)]),
    "crates": ([read("object.add", "physics.add"), change("Crates", *crates), *[picture(frame=f, of=["Floor"], **{"from": "front"}) for f in (20, 40, 80)], look(frame=200, find="Crate", facts=True)], [read("physics", "object.add", "physics.add"), change("Crates", *crates, happened=True)]),
    "colour": ([read("object.set"), change("Red", box("Ball", [0, 0, 1], [1, 1, 1]), do("object.set", color=[1, 0, 0])), picture(of=["Ball"])], [read("object.set"), change("Red", box("Ball", [0, 0, 1], [1, 1, 1]), do("object.set", color=[1, 0, 0]), picture="here")]),
    "tablecloth": ([read("object.add", "physics.add", "physics.cloth"), change("Cloth", *cloth), picture(frame=60, of=["Cloth"], **{"from": "corner"}), picture(frame=200, of=["Cloth"], **{"from": "corner"})], [read("physics", "object.add", "physics.add", "physics.cloth"), change("Cloth", *cloth, happened=True, picture="corner", frame=200)]),
    "door": ([read("object.add", "object.set"), change("Door", *door), *[c for d in (30, 60, 75, 90) for c in (change("Door", opened(d)), look(names=["Door"], facts=True))], change("Door", opened(0))], [read("object.add", "joint.room"), change("Door", *door, do("joint.room", of="Door", at=[0, 0, 1], axis=[0, 0, 1], low=0, high=90))]),
    "film": ([read("film.set", "set.add", "character.add", "shot.add", "shot.camera", "action.add"), change("Film", *film), ("check", {})], [read("film", "film.set", "set.add", "character.add", "shot.add", "shot.camera", "action.add"), change("Film", *film), ("check", {})]),
    "tree": ([read("tree.add"), change("Tree", do("tree.add", kind="Oak", height=5, seed=3, at=[4, 4, 0])), picture(**{"from": "corner"}), look(find="Oak")], [read("tree.add"), change("Tree", do("tree.add", kind="Oak", height=5, seed=3, at=[4, 4, 0]), picture="corner")]),
}


class Talk:
    def __init__(self, program):
        self.home = tempfile.TemporaryDirectory()
        run = self.home.name + "/run"
        os.mkdir(run, 0o700)
        env = {**os.environ, "HOME": self.home.name, "XDG_RUNTIME_DIR": run}
        env.pop("XDG_CONFIG_HOME", None), env.pop("XDG_STATE_HOME", None)
        self.window = subprocess.Popen([program, "--do", "run app.ai may=Edit; run app.ai_wait seconds=55"], env=env, cwd=self.home.name, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.p = subprocess.Popen([program, "--mcp"], env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
        self.n = 0

    def ask(self, method, given):
        self.n += 1
        self.p.stdin.write(json.dumps({"jsonrpc": "2.0", "id": self.n, "method": method, "params": given}) + "\n")
        self.p.stdin.flush()
        return json.loads(self.p.stdout.readline())["result"]

    def call(self, tool, given):
        began = time.monotonic()
        while True:
            r = self.ask("tools/call", {"name": tool, "arguments": given})
            text = "".join(c.get("text", "") for c in r["content"])
            if "No BeeModel window lets" not in text or time.monotonic() - began > 20:
                break
            time.sleep(0.1)
        n = tokens(text)
        for c in r["content"]:
            if c["type"] == "image":
                w, h = struct.unpack(">II", base64.b64decode(c["data"])[16:24])
                n += w * h // 750
        return n, text, bool(r.get("isError"))

    def close(self):
        self.p.stdin.close()
        self.p.wait(5)
        self.window.kill()
        self.window.wait()
        self.home.cleanup()


def work(program, name, before):
    t = Talk(program)
    try:
        start = tokens(t.ask("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "tokens", "version": "1"}})["instructions"])
        start += tokens(json.dumps(t.ask("tools/list", {})["tools"], ensure_ascii=False))
        calls = JOBS[name][0 if before else 1]
        wrote = heard = bad = 0
        for tool, given in calls:
            wrote += tokens(json.dumps(given)) + 20
            n, text, wrong = t.call(tool, given)
            heard += n
            if os.environ.get("SHOW"):
                print(f"--- {name}: {tool} {n}\n{text[:3000]}", file=sys.stderr)
            bad += wrong
        # Only the mistakes that belong to the job.
        want = (len(wrong_calls) if before else 1) if name == "five mistakes" else 0
        if bad != want:
            raise SystemExit(f"{name}: {bad} calls went wrong, and not {want}")
        return start, len(calls), wrote, heard
    finally:
        t.close()


wrong_calls = wrong
if __name__ == "__main__":
    program, *rest = sys.argv[1:]
    program = os.path.abspath(program)
    before = "--before" in rest
    names = [r for r in rest if r != "--before"] or list(JOBS)
    with concurrent.futures.ThreadPoolExecutor(3) as pool:
        done = list(pool.map(lambda n: work(program, n, before), names))
    print(f"{'':15}{'told first':>11}{'calls':>7}{'written':>9}{'read':>7}{'all':>8}")
    large = []
    for name, (start, calls, wrote, heard) in zip(names, done):
        whole = start + wrote + heard
        print(f"{name:15}{start:11}{calls:7}{wrote:9}{heard:7}{whole:8}")
        if not before and wrote + heard > MOST[name]:
            large.append(f"{name} writes and reads {wrote + heard} tokens, and {MOST[name]} are the most")
    print(f"{'together':15}{sum(d[0] for d in done):11}{sum(d[1] for d in done):7}{sum(d[2] for d in done):9}{sum(d[3] for d in done):7}{sum(sum(d) - d[1] for d in done):8}")
    if not before and done[0][0] > TOLD:
        large.append(f"an AI is told {done[0][0]} tokens before it begins, and {TOLD} are the most")
    if large:
        raise SystemExit("FAIL: " + "; ".join(large))
