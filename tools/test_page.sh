#!/usr/bin/env bash
# Exports web pages from BeeModel, without a window: what is in them, and that they let nothing in or out. With node, Playwright and its
# Chromium it also opens them as a computer and as a phone, without a network, and turns, plays, taps and saves.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"; model="$PWD/build/beemodel"
fail() { echo "FAIL: $*" >&2; exit 1; }
python3 tools/gen_page.py --check || fail "the viewer isn't the one of BeeModel/ops/page"
library="$(npm root -g 2>/dev/null || true)"
browsers="${PLAYWRIGHT_BROWSERS_PATH:-$HOME/.cache/ms-playwright}"
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { "$model" "$@" 2>&1; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }

# From the window: the kind and the choices are kept, and saving is off until it is asked for.
said="$(do_it --preferences "$HOME/likes" --size 1280x1100 --do "click File; click Export…; click Kind; click Web page; dump; type thing; key Enter; dump")"
has 'menu "Kind" Web page'; has 'May be saved'; has 'Seen first'
[[ -s thing.html ]] || fail "thing.html isn't there: $said"
cp thing.html before.html
said="$(do_it --do "try file.export path=thing.html")"
said="$(do_it --do "try file.export path=first.html picture=true")"; has "F12 makes one"
[[ ! -e first.html ]] || fail "a page with a picture that was never made"
cmp -s thing.html before.html || fail "a page was written over without asking"
echo "ok: from the window, and nothing is written over"

do_it --do "run select.all; run object.delete; run character.add like=Mika; run file.export path=mika.html clips=all save=true" >/dev/null &
do_it cartoon --do "run file.export path=cartoon.html" >/dev/null &
do_it meadow --do "run file.export path=meadow.html" >/dev/null &
do_it --size 640x400 --do "run file.export path=plain.glb" >/dev/null &
wait
python3 -I - "$HOME" "$root" <<'P' || fail "a page isn't as it should be"
import base64, hashlib, json, re, struct, sys, zlib
def page(name):
    t = open(name, encoding="utf-8").read()
    rules = re.search(r'Content-Security-Policy" content="([^"]+)"', t)[1]
    assert rules.startswith("default-src 'none'; ") and "unsafe" not in rules and "http" not in rules, rules
    for what, text in (("script", re.findall(r"<script>(.*?)</script>", t, re.S)), ("style", re.findall(r"<style>(.*?)</style>", t, re.S))):
        assert len(text) == 1 and f"{what}-src 'sha256-{base64.b64encode(hashlib.sha256(text[0].encode()).digest()).decode()}'" in rules, what
    for there in re.findall(r'(?:src|href)="([^"]{5})', t): assert there == "data:", there
    # Nothing of this computer.
    d = zlib.decompress(base64.b64decode(re.search(r'id="model">([^<]*)<', t)[1]))
    for private in sys.argv[1:]: assert private not in t and private.encode() not in d, private
    size = struct.unpack_from("<4sII", d); assert size == (b"glTF", 2, len(d)), size
    return json.loads(re.search(r'id="stage">([^<]*)<', t)[1]), json.loads(d[20:20 + struct.unpack_from("<I", d, 12)[0]])
stage, g = page("mika.html"); assert stage["save"] and len(g["animations"]) == 26 and len(g["skins"]) == 1
stage, g = page("cartoon.html"); assert not stage["save"] and any("bee_toon" in m.get("extras", {}) for m in g["materials"])
assert b"bee_toon" not in open("plain.glb", "rb").read()
page("thing.html")
# Ten thousand tufts of grass are places of a few meshes.
stage, g = page("meadow.html"); assert len(g["nodes"]) > 10000 and len(g["meshes"]) < 200, (len(g["nodes"]), len(g["meshes"]))
P
echo "ok: a page has the model and the viewer, lets only those run, and knows nothing of this computer"

if ! NODE_PATH="$library" node -e 'require("playwright")' 2>/dev/null; then echo "left out: opening them in a browser needs node and Playwright"; exit 0; fi
cat >look.js <<'J'
const { chromium, devices } = require('playwright'), fs = require('fs');
const need = (ok, why) => { if (!ok) throw new Error(why); };
(async () => {
    const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
    const open = async (name, as) => {
        const c = await b.newContext({ ...as, acceptDownloads: true }), p = await c.newPage(), wrong = [];
        await c.setOffline(true);
        p.on('pageerror', e => wrong.push(String(e)));
        p.on('console', m => { if (m.type() === 'error') wrong.push(m.text()); });
        p.on('request', r => { if (!/^(file|data|blob):/.test(r.url())) wrong.push('asks for ' + r.url()); });
        await p.goto('file://' + process.cwd() + '/' + name);
        await p.waitForFunction(() => document.querySelector('#no').hidden && !document.querySelector('#hint').hidden, null, { timeout: 30000 });
        return [p, wrong];
    };
    const time = p => p.evaluate(() => +document.querySelector('#along').value);
    const still = async p => { await p.click('#go'); await p.waitForTimeout(700); return p.screenshot(); };
    // As a phone.
    let [p, wrong] = await open('mika.html', devices['Pixel 7']);
    await p.selectOption('#which', { label: 'Wave' });
    const t = await time(p); await p.waitForFunction(t => +document.querySelector('#along').value !== t, t);
    await p.tap('#go');
    const { width, height } = p.viewportSize();
    await p.touchscreen.tap(width / 2, height / 2);
    await p.waitForFunction(() => /^Mika/.test(document.querySelector('#told').innerText) && /\d (cm|m) high/.test(document.querySelector('#told').innerText));
    const [d] = await Promise.all([p.waitForEvent('download'), p.tap('#save')]);
    need(d.suggestedFilename() === 'mika.glb', 'saved as ' + d.suggestedFilename());
    await d.saveAs('saved.glb');
    need(!wrong.length, wrong.join('\n'));
    // As a computer: a drag turns it, and the button brings it back.
    [p, wrong] = await open('cartoon.html', { viewport: { width: 700, height: 450 } });
    need(await p.isHidden('#save'), 'it can be saved though nobody said so');
    const before = await still(p);
    await p.mouse.move(300, 200); await p.mouse.down(); await p.mouse.move(420, 220, { steps: 4 }); await p.mouse.up(); await p.waitForTimeout(900);
    need(!before.equals(await p.screenshot()), 'a drag turns nothing');
    need(!wrong.length, wrong.join('\n'));
    await b.close();
})().catch(e => { console.error(e.message); process.exit(1); });
J
NODE_PATH="$library" PLAYWRIGHT_BROWSERS_PATH="$browsers" timeout 100 node look.js || fail "a page doesn't do in a browser what it should"
said="$(do_it saved.glb --do "run scene.list; title")"; has '"Mika'; grep -qF "can't be" <<<"$said" && fail "what a page saved can't be read: $said"
echo "ok: in a browser, as a phone and as a computer, without a network"
