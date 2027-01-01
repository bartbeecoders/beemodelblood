#!/usr/bin/env python3
"""Puts the web page of File, Export (BeeModel/ops/page) into BeeModel/ops/src/viewer.blood, with the
sums by which the page lets nothing but its own script and style run. Run it after a change of those
files; with --check it only says whether that was done.
"""
import base64
import hashlib
import os
import sys

TOP = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'BeeModel', 'ops'))
TO = os.path.join(TOP, 'src', 'viewer.blood')
out = ['/// The viewer that goes into a web page with a model. Made of BeeModel/ops/page by tools/gen_page.py: change it there.', 'namespace bee_ops', '']
for name in ('css', 'html', 'js'):
    text = open(os.path.join(TOP, 'page', 'page.' + name), encoding='utf-8').read().strip()
    if '"#' in text or '</script' in text or '</style' in text:
        sys.exit('page.%s has "# or an end of the element that it is in' % name)
    out.append('const PAGE_%s: str = r#"%s"#' % (name.upper(), text))
    if name != 'html':
        out.append('const PAGE_%s_SUM: str = "sha256-%s"' % (name.upper(), base64.b64encode(hashlib.sha256(text.encode()).digest()).decode()))
new = '\n'.join(out) + '\n'
if '--check' in sys.argv:
    if not os.path.exists(TO) or open(TO, encoding='utf-8').read() != new:
        sys.exit('BeeModel/ops/src/viewer.blood is older than BeeModel/ops/page: run tools/gen_page.py')
else:
    open(TO, 'w', encoding='utf-8').write(new)
