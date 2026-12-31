#!/usr/bin/env python3
"""The pictures and films of the website, made by BeeModel itself.

Each one is a run of the built program without a window: it starts with a scene
that comes with it (the words that ./run.sh takes), a sample file, or a script in
tools/scenes, a few more commands arrange that, and the picture lands in media/.
It runs with a home folder of its own, so nothing of the person who runs this
shows, and nothing of theirs is changed.

  python3 BeeModelHome/tools/capture.py [--gpu | --cpu] [--quick] [name ...]

Needs a build (./run.sh build), a Vulkan driver, Pillow, and ffmpeg for the films.
BeeModel chooses who follows the rays, the graphics card or the processor; --gpu and
--cpu say it. --quick makes everything small and grainy, to see whether it works.
"""
import os
import subprocess
import sys
import tempfile

HOME = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
ROOT = os.path.dirname(HOME)
SCENES = os.path.join(HOME, 'tools', 'scenes')
BIN = os.path.join(ROOT, 'build', 'beemodel')
WIDGETS = os.path.join(ROOT, 'build', 'widgets')
MEDIA = os.path.join(HOME, 'media')
DEVICE = ' device=GPU' if '--gpu' in sys.argv else ' device=CPU' if '--cpu' in sys.argv else ''
QUICK = '--quick' in sys.argv
ONLY = [a for a in sys.argv[1:] if not a.startswith('--')]

DESK = os.path.join(ROOT, 'BeeModel', 'rhino', 'samples', 'desk.3dm')
SKY = 'run file.sky path="%s/pictures/evening.exr";' % SCENES
DAY = 'run render.set sky=0.55,0.62,0.72; run object.add kind=Sun name=Day at=3,-5,9 turn=42,12,25; run light.set power=3 size=3;'


def camera(at, turn, length=50):
    return 'run object.add kind=Camera name=Eye at=%s turn=%s; run camera.set name=Eye length=%d use=true;' % (at, turn, length)


BRIDGE = 'run object.set name=Camera at=17,-27,15.5 turn=64.5,0,32;'
# name -> (what it starts with: a word, a file or a script of tools/scenes; commands after it)
SHOTS = {
    'modifiers': ('modifiers.txt', ''),
    'sketch': ('sketch', ''),
    'materials': ('materials.txt', 'wheel 2;'),
    'nodes': ('nodes', 'move 560 260; wheel -3;'),
    'uv': ('uv.txt', 'move 1000 500; run view.shading kind=Material; run view.all; wheel -2; run select.object name=Crate;'),
    'paint': ('paint', ''),
    'sculpt': ('sculpt', ''),
    'cad': ('cad', 'move 640 500; wheel -2;'),
    'animation': ('moving', 'run time.go to=20;'),
    'bones': ('bones', 'run time.go to=8;'),
    'weights': ('weights', 'move 640 300; wheel -2;'),
    'physics': ('falling', 'run time.go to=60; move 700 500; wheel -2;'),
    'breaking': ('breaking', 'run time.go to=45;'),
    'water': ('float', 'run time.go to=50;'),
    'cloth': ('cloth', 'run time.go to=70; move 700 550; wheel -2;'),
    'rhino': (DESK, 'wait 5; key Escape; run select.none; run view.all; move 640 500; wheel -2;'),
}
RENDERS = {
    'table': ('--still', ''),
    'patterns': ('nodes', ''),
    'chair': ('materials.txt', 'run render.set sky=0.5,0.52,0.56;'),
    'parts': ('cad', 'run object.add kind=Plane name=Floor at=4.5,0,0 size=60,60,1 color=0.32,0.34,0.38; '
              'run object.add kind=Area name=Key at=2,-6,9 turn=33,0,0; run light.set power=1400 size=5; ' + camera('5.1,-13.5,8.5', '60,0,0')),
    'bridge': ('joints.txt', BRIDGE + SKY + ' run object.set name=Sun turn=52,12,-35; run select.object name=Sun; run light.set power=2 size=3; run time.go to=150;'),
    'evening': ('looks.txt', ''),
    'pool': ('float', DAY + ' run time.go to=60; move 640 520; wheel -2;'),
    'wreck': ('breaking', DAY + ' run time.go to=45; move 760 520; wheel -2;'),
    'desk': (DESK, 'wait 5; key Escape; run object.add kind=Plane name=Ground at=0,0,-0.1 size=60,60,1 color=0.3,0.32,0.36; move 640 500; wheel -3;' + DAY),
}
# and the last frame
FILMS = {
    'mill': ('animation.txt', 'run object.set name=Camera at=0,-17,7.5 turn=68,0,0;', 96),
    'fall': ('falling', DAY + ' move 700 480; wheel -2;', 120),
}


def scene(start, more):
    """-> (the arguments that it starts with, the script)."""
    if not start.endswith('.txt'):
        return [start], more
    with open(os.path.join(SCENES, start)) as f:
        text = ' '.join(l.strip() for l in f if not l.startswith('#'))
    return ['--still'], text.replace('PICTURES', os.path.join(SCENES, 'pictures')) + ' ' + more


def run(binary, start, script, size='1600x1000'):
    with tempfile.TemporaryDirectory(prefix='bee-site-') as d:
        env = {k: v for k, v in os.environ.items() if not k.startswith('XDG_CONFIG') and not k.startswith('XDG_STATE')}
        r = subprocess.run([binary, *start, '--size', size, '--do', script.strip().rstrip(';')],
                           capture_output=True, text=True, timeout=7200, cwd=d, env=dict(env, HOME=d))
    if r.returncode:
        sys.exit('%s failed (%d): %s' % (os.path.basename(binary), r.returncode, (r.stdout + r.stderr)[-800:]))
    return r.stdout + r.stderr


def picture(name, binary, start, script, size='1600x1000'):
    from PIL import Image
    out = os.path.join(MEDIA, 'shots', name + '.png')
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='bee-site-') as d:
        ppm = os.path.join(d, 'shot.ppm')
        log = run(binary, start, '%s wait 1; shot %s' % (script, ppm), size)
        if not os.path.exists(ppm):
            sys.exit('%s: no picture: %s' % (name, log[-800:]))
        Image.open(ppm).convert('RGB').save(out)
    print('   shots', name, flush=True)


def wanted(name):
    return not ONLY or name in ONLY


def main():
    unknown = set(ONLY) - {'beeui', *SHOTS, *RENDERS, *FILMS}
    if unknown:
        sys.exit('no picture is called ' + ', '.join(sorted(unknown)))
    for binary in (BIN, WIDGETS):
        if not os.path.exists(binary):
            sys.exit('%s is missing: build it with ./run.sh build' % binary)
    for name, (start, more) in SHOTS.items():
        if wanted(name):
            picture(name, BIN, *scene(start, more))
    if wanted('beeui'):
        picture('beeui', WIDGETS, [], 'wait 3;', '1200x760')
    large = 'width=320 height=180 samples=4' if QUICK else 'width=1600 height=900 samples=128'
    small = 'width=320 height=180 samples=2' if QUICK else 'width=960 height=540 samples=16'
    for kind, jobs in (('renders', RENDERS), ('video', FILMS)):
        os.makedirs(os.path.join(MEDIA, kind), exist_ok=True)
        for name, (start, more, *last) in jobs.items():
            if not wanted(name):
                continue
            out = os.path.join(MEDIA, kind, name + ('.png' if kind == 'renders' else '.mp4'))
            if os.path.exists(out):
                os.remove(out)
            if kind == 'renders':
                make = ' run render.set %s denoise=true; run render.start%s; run render.save path="%s" replace=true' % (large, DEVICE, out)
            else:
                make = ' run render.set %s denoise=true; run render.film start=1 end=%d%s path="%s" replace=true' % (small, 8 if QUICK else last[0], DEVICE, out)
            log = run(BIN, *scene(start, more + make))
            if not os.path.exists(out):
                sys.exit('%s: no result: %s' % (name, log[-800:]))
            print('  ', kind, name, flush=True)


if __name__ == '__main__':
    main()
