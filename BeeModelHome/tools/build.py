#!/usr/bin/env python3
"""Builds the static website into BeeModelHome/site/.

  - pages from src/ (index.html, releases.html) with the shared header and
    footer and the release facts filled in;
  - the numbers on the front page, the version and the list of commands, read
    from the sources next door, so BeeModel doesn't have to be built for this;
  - the releases page and an Atom feed from CHANGELOG.md, with the downloads of
    each release from GitHub (gh or the public API). A version that has no
    release there is shown without one, and the page says how to build it;
  - media/ (tools/capture.py) made web-sized: WebP images at two sizes,
    H.264 MP4s with WebP posters. Missing media keep what site/ already has.

  python3 BeeModelHome/tools/build.py [--offline] [--no-media]
"""
import datetime as dt
import html
import json
import os
import re
import shutil
import subprocess
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
HOME = os.path.abspath(os.path.join(HERE, '..'))
ROOT = os.path.abspath(os.path.join(HOME, '..'))
SRC = os.path.join(HOME, 'src')
SITE = os.path.join(HOME, 'site')
MEDIA = os.path.join(HOME, 'media')
APP = os.path.join(ROOT, 'BeeModel')
REPO = 'bartbeecoders/beemodelblood'
GH = 'https://github.com/' + REPO
OFFLINE = '--offline' in sys.argv
NO_MEDIA = '--no-media' in sys.argv

# name -> where it comes from, below media/
IMAGES = {n: 'shots/%s.png' % n for n in
          ('modifiers', 'materials', 'nodes', 'uv', 'paint', 'sculpt', 'sketch', 'cad', 'rhino', 'animation',
           'bones', 'weights', 'physics', 'breaking', 'water', 'cloth', 'beeui')}
IMAGES.update({n: 'renders/%s.png' % n for n in ('table', 'parts', 'chair', 'patterns', 'bridge', 'evening', 'pool', 'wreck', 'desk')})
VIDEOS = {n: os.path.join(MEDIA, 'video', n + '.mp4') for n in ('mill', 'fall')}


# ---- the changelog --------------------------------------------------------------
def inline(text):
    """Markdown inline -> HTML: code, bold, italics, links (repo-relative ones to GitHub)."""
    out, parts = [], re.split(r'(`[^`]+`)', text)
    for p in parts:
        if p.startswith('`') and p.endswith('`') and len(p) > 1:
            out.append('<code>%s</code>' % html.escape(p[1:-1]))
            continue
        p = html.escape(p, quote=False)
        p = re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', p)
        p = re.sub(r'(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])', r'<i>\1</i>', p)

        def link(m):
            label, url = m.group(1), m.group(2)
            if not re.match(r'[a-z]+:', url):
                url = '%s/blob/main/%s' % (GH, url.lstrip('./'))
            return '<a href="%s">%s</a>' % (html.escape(url), label)
        p = re.sub(r'\[([^\]]+)\]\(([^)\s]+)\)', link, p)
        out.append(p)
    return ''.join(out)


def changelog():
    for d in (ROOT, APP):
        if os.path.exists(os.path.join(d, 'CHANGELOG.md')):
            text = open(os.path.join(d, 'CHANGELOG.md')).read()
            break
    else:
        return []                                                    # (no release yet)
    rel = []
    for m in re.finditer(r'^## \[(\d+\.\d+\.\d+)\] - (\d{4}-\d{2}-\d{2})\n(.*?)(?=^## \[|\Z)', text, re.S | re.M):
        ver, date, body = m.group(1), m.group(2), m.group(3)
        body = re.split(r'^\[[^\]]+\]: http', body, flags=re.M)[0]    # (the compare links)
        rel.append({'version': ver, 'date': date, 'body': body.strip()})
    return rel


def render_body(body):
    """-> (summary html, sections html, plain text summary)."""
    lines = body.splitlines()
    summary, html_out, items, para, rows = [], [], [], [], []
    seen_heading = False

    def flush_rows():                                                # a Markdown table
        if rows:
            cells = [[c.strip() for c in r.strip().strip('|').split('|')] for r in rows
                     if not re.fullmatch(r'\|?[\s:|-]+\|?', r.strip())]
            head, rest = cells[0], cells[1:]
            html_out.append('<table><thead><tr>%s</tr></thead><tbody>%s</tbody></table>' % (
                ''.join('<th>%s</th>' % inline(c) for c in head),
                ''.join('<tr>%s</tr>' % ''.join('<td>%s</td>' % inline(c) for c in r) for r in rest)))
            rows.clear()

    def flush_items():
        if items:
            html_out.append('<ul>' + ''.join('<li>%s</li>' % inline(i) for i in items) + '</ul>')
            items.clear()

    def flush_para():
        if para:
            t = ' '.join(para).strip()
            if not seen_heading and not html_out:
                summary.append(t)
            else:
                html_out.append('<p>%s</p>' % inline(t))
            para.clear()

    for line in lines:
        if line.startswith('|'):
            flush_para(); flush_items()
            rows.append(line)
            continue
        flush_rows()
        if line.startswith('### '):
            flush_para(); flush_items()
            seen_heading = True
            html_out.append('<h4>%s</h4>' % html.escape(line[4:].strip()))
        elif re.match(r'^\s*[-*] ', line) and not line.startswith('    '):
            flush_para()
            if line.startswith('  ') and items:                       # (a nested item: kept inline)
                items[-1] += ' — ' + re.sub(r'^\s*[-*] ', '', line)
            else:
                items.append(re.sub(r'^\s*[-*] ', '', line))
        elif line.strip() == '':
            flush_para()
            if items and not seen_heading:
                flush_items()
        elif items and line.startswith(' '):
            items[-1] += ' ' + line.strip()
        else:
            flush_items()
            para.append(line.strip())
    flush_para(); flush_items(); flush_rows()
    s = ' '.join(summary)
    if not s:                                                        # (no lead paragraph: the first item)
        first = re.search(r'^\s*[-*] (.+)$', body, re.M)
        s = first.group(1) if first else ''
    plain = re.sub(r'[`*]|\[([^\]]+)\]\([^)]+\)', lambda m: m.group(1) or '', s)
    return inline(s), ''.join(html_out), plain


# ---- GitHub releases ---------------------------------------------------------------------
def github_releases():
    if OFFLINE:
        return {}
    data = None
    try:
        r = subprocess.run(['gh', 'api', '--paginate', 'repos/%s/releases?per_page=100' % REPO],
                           capture_output=True, text=True, timeout=60)
        if r.returncode == 0:
            data = json.loads(r.stdout.replace('][', ','))
    except (OSError, subprocess.TimeoutExpired, ValueError):
        data = None
    if data is None:
        try:
            with urllib.request.urlopen('https://api.github.com/repos/%s/releases?per_page=100' % REPO, timeout=30) as f:
                data = json.load(f)
        except OSError:
            return {}
    out = {}
    for r in data:
        out[r['tag_name'].lstrip('v')] = {
            'url': r['html_url'], 'published': r.get('published_at', ''),
            'assets': {a['name']: (a['browser_download_url'], a['size']) for a in r.get('assets', [])},
        }
    return out


def human(n):
    if n < 4096:
        return '%d bytes' % n
    return '%.1f MB' % (n / 1048576) if n > 1048576 else '%d KB' % round(n / 1024)


def downloads(ver, gh):
    """The release's files, as GitHub has them -> [(url, name, size text, kind)]."""
    out = []
    for name, (url, size) in sorted((gh.get(ver) or {}).get('assets', {}).items()):
        kind = ('SHA256' if 'SHA256' in name else 'GPU' if 'gpu' in name else 'ZIP' if name.endswith('.zip')
                else 'TAR.GZ' if name.endswith('.tar.gz') else 'BIN')
        out.append((url, name, human(size), kind))
    return out


def lines(paths):
    n = 0
    for p in paths:
        with open(p, errors='replace') as f:
            n += sum(1 for _ in f)
    return n


def found(pattern, *path):
    """What the group in the pattern is in a file of the repository."""
    with open(os.path.join(ROOT, *path)) as f:
        m = re.search(pattern, f.read())
    return m.group(1) if m else sys.exit('nothing like %s in %s' % (pattern, os.path.join(*path)))


def app_version():
    return found(r'const VERSION: str = "([^"]+)"', 'BeeModel', 'app', 'src', 'version.blood')


def sources(folder, *ends):
    """The files of git below a folder, so that what a build makes doesn't count."""
    r = subprocess.run(['git', '-C', ROOT, 'ls-files', folder], capture_output=True, text=True, check=True)
    return [os.path.join(ROOT, p) for p in r.stdout.split('\n') if p.endswith(ends)]


def commands(paths):
    """How many commands are declared, in the packages' tables."""
    ids = set()
    for p in paths:
        if not p.endswith('_tests.blood'):
            with open(p) as f:
                ids.update(re.findall(r'bee_commands\.Command \{ id: "([a-z._]+)"', f.read()))
    return len(ids) or sys.exit('no commands found')


SOURCE_BLOCK = '''<div class="dl-files">
            <a class="dl-file" href="%(gh)s"><span class="ext">GIT</span><span class="name">github.com/%(repo)s</span><span class="size">source</span></a>
            <a class="dl-file" href="%(gh)s/archive/refs/heads/main.tar.gz"><span class="ext">TAR.GZ</span><span class="name">beemodelblood-main.tar.gz</span><span class="size">snapshot</span></a>
            <a class="dl-file" href="https://blood-lang.org/"><span class="ext">BLOOD</span><span class="name">The compiler, version %(blood)s</span><span class="size">blood-lang.org</span></a>
          </div>'''


# ---- pages ----------------------------------------------------------------------------------------
def page(name, tokens):
    text = open(os.path.join(SRC, name)).read()
    header = open(os.path.join(SRC, 'partials', 'header.html')).read()
    footer = open(os.path.join(SRC, 'partials', 'footer.html')).read()
    nav = {'NAV_FEATURES': '', 'NAV_RELEASES': ' aria-current="page"' if name == 'releases.html' else ''}
    text = text.replace('{{HEADER}}', header).replace('{{FOOTER}}', footer)
    for k, v in {**tokens, **nav}.items():
        text = text.replace('{{%s}}' % k, str(v))
    # (nginx lets browsers keep pictures for 30 days: a new build gets new addresses)
    text = re.sub(r'(assets/(?:img|video)/[\w-]+\.(?:webp|mp4|svg))', r'\1?v=' + tokens['STAMP'], text)
    left = re.findall(r'\{\{[A-Z_]+\}\}', text)
    if left:
        sys.exit('%s: tokens not filled: %s' % (name, sorted(set(left))))
    with open(os.path.join(SITE, name), 'w') as f:
        f.write(text)


def release_cards(rels, gh, latest):
    cards = []
    for i, r in enumerate(rels):
        v = r['version']
        summ, body, _ = render_body(r['body'])
        d = downloads(v, gh)
        info = gh.get(v) or {}
        has_bin = bool(info.get('assets'))
        links = ['<a href="%s">Release page</a>' % html.escape(info['url'])] if info else []       # (no tag: no such page)
        if has_bin and d:
            links.insert(0, '<a href="%s">Download · %s</a>' % (html.escape(d[0][0]), d[0][2]))
        links.append('<a href="%s%s">Source</a>' % (GH, '/tree/v' + v if info else ''))
        date = dt.date.fromisoformat(r['date']).strftime('%-d %B %Y')
        pill = '<span class="rel-pill">LATEST</span>' if v == latest else ''
        title = ''
        m = re.match(r'^(Stage [A-Z][^.(]*|"[^"]+")', r['body'])
        cards.append('''    <article class="release%s" id="v%s">
      <div class="rel-card">
        <div class="rel-head"><h3><span class="rel-ver">v%s</span></h3>%s<span class="rel-date">%s</span>
          <div class="rel-links">%s</div></div>
        <div class="rel-sum">%s</div>
        <details%s><summary>Everything in this release</summary><div class="rel-body">%s</div></details>
      </div>
    </article>''' % (' latest' if v == latest else '', v, v, pill, date, ''.join(links), summ,
                     ' open' if i == 0 else '', body))
    if not cards:
        return '''    <div class="rel-empty">
      <h3>No tagged release yet</h3>
      <p>BeeModel in Blood is at <b>v%s</b>. Until the first tagged release, the way in is
        <a href="index.html#download">the source</a>. <a href="%s/blob/main/Docs/plan.html">The plan</a> tells what each step brought.</p>
      <p>The earlier editions: <a href="https://github.com/bartbeecoders/beemodelrt">BeeModel in Rattle</a>,
        <a href="https://github.com/bartbeecoders/beemodelzig">in Zig</a>, and
        <a href="https://github.com/bartbeecoders/beemodel/releases">every release of the assembly edition, up to 1.3.1</a>.</p>
    </div>''' % (app_version(), GH)
    return '\n'.join(cards)


def atom(rels, gh):
    now = dt.datetime.now(dt.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
    entries = []
    for r in rels[:30]:
        v = r['version']
        _, body, plain = render_body(r['body'])
        url = (gh.get(v) or {}).get('url', 'https://beemodel.hideterms.com/releases.html#v' + v)
        entries.append('''  <entry>
    <title>BeeModel %s</title>
    <id>tag:beemodel.hideterms.com,2026:v%s</id>
    <link href="%s"/>
    <updated>%sT12:00:00Z</updated>
    <summary>%s</summary>
    <content type="html">%s</content>
  </entry>''' % (v, v, html.escape(url), r['date'], html.escape(plain), html.escape(body)))
    return '''<?xml version="1.0" encoding="utf-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <title>BeeModel releases</title>
  <id>https://beemodel.hideterms.com/releases.xml</id>
  <link href="https://beemodel.hideterms.com/releases.html"/>
  <link rel="self" href="https://beemodel.hideterms.com/releases.xml"/>
  <updated>%s</updated>
%s
</feed>
''' % (now, '\n'.join(entries))


# ---- media ---------------------------------------------------------------------------------------------
def build_media():
    if not os.path.isdir(MEDIA):
        print('  (no media/: kept the pictures that site/ has)')
        return
    from PIL import Image
    img_dir = os.path.join(SITE, 'assets', 'img')
    vid_dir = os.path.join(SITE, 'assets', 'video')
    os.makedirs(img_dir, exist_ok=True)
    os.makedirs(vid_dir, exist_ok=True)
    for name, rel in IMAGES.items():
        src = os.path.join(MEDIA, rel)
        if not os.path.exists(src):
            print('  (no %s: kept what site/ has)' % rel)
            continue
        im = Image.open(src).convert('RGB')
        for suffix, width, q in (('', 1600, 84), ('-sm', 800, 80)):
            out = im.copy()
            if out.width > width:
                out = out.resize((width, round(out.height * width / out.width)), Image.LANCZOS)
            out.save(os.path.join(img_dir, name + suffix + '.webp'), 'WEBP', quality=q, method=6)
    for name, src in VIDEOS.items():
        if not os.path.exists(src):
            print('  (no %s: kept what site/ has)' % src)
            continue
        out = os.path.join(vid_dir, name + '.mp4')
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', src, '-an', '-vf', 'scale=1280:-2',
                        '-c:v', 'libx264', '-preset', 'slow', '-crf', '27', '-pix_fmt', 'yuv420p',
                        '-movflags', '+faststart', out], check=True)
        poster = os.path.join(vid_dir, name + '.png')
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-ss', '2.5', '-i', out, '-frames:v', '1', poster],
                       check=True)
        Image.open(poster).convert('RGB').save(poster[:-4] + '.webp', 'WEBP', quality=80)
        os.remove(poster)
        print('  video', name, human(os.path.getsize(out)))


def main():
    os.makedirs(SITE, exist_ok=True)
    for sub in ('css', 'js', 'img'):
        d = os.path.join(SRC, 'assets', sub)
        if os.path.isdir(d):
            shutil.copytree(d, os.path.join(SITE, 'assets', sub), dirs_exist_ok=True)
    shutil.copy(os.path.join(SRC, 'favicon.svg'), SITE)
    if not NO_MEDIA:
        build_media()

    rels = changelog()
    gh = github_releases()
    # the download: the newest release whose files are published; none yet:
    # the source. The page asks GitHub again when it loads.
    published = [r['version'] for r in rels if (gh.get(r['version']) or {}).get('assets')]
    version = app_version()
    blood = found(r'toolchain: "([^"]+)"', 'workspace.blood')
    if rels and rels[0]['version'] != version:
        sys.exit('CHANGELOG.md begins with %s, but BeeModel/app/src/version.blood says %s' % (rels[0]['version'], version))
    if published:
        latest = published[0]
        date = dt.date.fromisoformat(rels[[r['version'] for r in rels].index(latest)]['date']).strftime('%-d %B %Y')
        files = '<div class="dl-files">\n' + '\n'.join(
            '            <a class="dl-file" href="%s"><span class="ext">%s</span><span class="name">%s</span>'
            '<span class="size">%s</span></a>' % (html.escape(u), k, html.escape(n), s)
            for u, n, s, k in downloads(latest, gh)) + '\n          </div>'
        status = 'Released %s · <a href="%s">release notes</a> · <a href="releases.html">all releases</a>' % (
            date, html.escape(gh[latest]['url']))
        badge = 'Latest <b>v%s</b> · %s' % (latest, date)
    else:
        latest = version
        files = SOURCE_BLOCK % {'gh': GH, 'repo': REPO, 'blood': blood}
        status = 'Build it from source. <a href="releases.html">What is in each version</a>'
        badge = 'Version <b>%s</b>' % version

    src, ui = sources('BeeModel', '.blood'), sources('BeeUi', '.blood')
    foreign = sources('BeeModel', '.c', '.h') + sources('BeeUi', '.c', '.h')
    tokens = {
        'VERSION': latest, 'BLOOD': blood,
        'LATEST_BADGE': badge, 'DL_FILES': files, 'DL_STATUS': status,
        'N_FILES': len(src) + len(ui), 'KLOC': round(lines(src + ui) / 1000), 'C_KLOC': '%.1f' % (lines(foreign) / 1000),
        'UI_FILES': len(ui), 'UI_KLOC': round(lines(ui) / 1000),
        'N_OPS': commands(src + ui), 'N_FORMATS': 7,          # (blend, 3dm, glb, gltf, obj, stl, step)
        'REL_LEAD': ('%d version%s since %s. Free to download and use '
                     'under the MIT license.'
                     % (len(rels), '' if len(rels) == 1 else 's', dt.date.fromisoformat(rels[-1]['date']).strftime('%-d %B %Y')))
        if rels else 'BeeModel in Blood has no numbered version yet.',
        'YEAR': dt.date.today().year,
        'STAMP': dt.datetime.now().strftime('%Y%m%d%H%M'),
        'RELEASES': release_cards(rels, gh, latest),
    }
    page('index.html', tokens)
    page('releases.html', tokens)
    for sub, names in (('img', {n + e for n in IMAGES for e in ('.webp', '-sm.webp')} | {'logo.svg'}),
                       ('video', {n + e for n in VIDEOS for e in ('.mp4', '.webp')})):
        for old in set(os.listdir(os.path.join(SITE, 'assets', sub))) - names:       # (what no page shows any more)
            os.remove(os.path.join(SITE, 'assets', sub, old))
    with open(os.path.join(SITE, 'releases.xml'), 'w') as f:
        f.write(atom(rels, gh))
    with open(os.path.join(SITE, 'robots.txt'), 'w') as f:
        f.write('User-agent: *\nAllow: /\nSitemap: https://beemodel.hideterms.com/sitemap.xml\n')
    with open(os.path.join(SITE, 'sitemap.xml'), 'w') as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
                '  <url><loc>https://beemodel.hideterms.com/</loc></url>\n'
                '  <url><loc>https://beemodel.hideterms.com/releases.html</loc></url>\n</urlset>\n')
    print('site/: v%s (%d in the changelog%s), %d files' % (
        latest, len(rels), '' if gh else ', none on GitHub', sum(len(f) for _, _, f in os.walk(SITE))))


if __name__ == '__main__':
    main()
