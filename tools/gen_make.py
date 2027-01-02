#!/usr/bin/env python3
"""Puts what Blender runs for File, Export (BeeModel/ops/blender/make.py) into BeeModel/ops/src/maker.blood.
Run it after a change of that file; with --check it only says whether that was done.
"""
import os
import sys

TOP = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'BeeModel', 'ops'))
TO = os.path.join(TOP, 'src', 'maker.blood')
text = open(os.path.join(TOP, 'blender', 'make.py'), encoding='utf-8').read()
if '"#' in text:
    sys.exit('make.py has "#, which ends the text that it is put in')
new = '/// What Blender runs to make a .blend: BeeModel/ops/blender/make.py, put here by tools/gen_make.py. Change it there.\nnamespace bee_ops\n\npub const MAKER: str = r#"%s"#\n' % text
if '--check' in sys.argv:
    if not os.path.exists(TO) or open(TO, encoding='utf-8').read() != new:
        sys.exit('BeeModel/ops/src/maker.blood is older than BeeModel/ops/blender/make.py: run tools/gen_make.py')
else:
    open(TO, 'w', encoding='utf-8').write(new)
