#!/usr/bin/env bash
# Whether BeeModel/rhino finds in Rhino files what McNeel's own library does: the same objects with their names, layers, colours,
# points, faces and sizes, and solids that are closed and as large as the meshes that Rhino kept of them. Then the smaller ones are
# damaged and cut off, thousands of times: none may stop the program.
#
#   tools/test_rhino.sh FOLDER [TIMES]    with .3dm files, also in folders in it; TIMES: how often each small one is damaged (40)
#
# It needs rhino3dm for Python (pip install rhino3dm), and many files are in https://github.com/mcneel/opennurbs, example_files.
set -euo pipefail
from="$PWD"; cd "$(dirname "$0")/.."
[[ $# -ge 1 ]] || { echo "test_rhino.sh: which folder?" >&2; exit 2; }
folder="$(cd "$from" && cd "$1" && pwd)"; times="${2:-40}"
python="${PYTHON:-python3}"
"$python" -c 'import rhino3dm' 2>/dev/null || { echo "test_rhino.sh: no rhino3dm: pip install rhino3dm" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/all" "$tmp/small"
while IFS= read -r -d '' f; do
    name="${f#"$folder"/}"; name="${name//\//_}"
    ln -s "$f" "$tmp/all/$name"
    if (($(stat -Lc %s "$f") < 100000)); then ln -s "$f" "$tmp/small/$name"; fi
done < <(find -L "$folder" -type f -iname '*.3dm' -print0)
blood build bee_rhino_interop.main -o "$tmp/run"
"$tmp/run" "$tmp/all" 16 > "$tmp/found"
"$python" -I BeeModel/rhino_interop/compare.py "$tmp/all" "$tmp/found" || bad=1
"$tmp/run" --harm "$tmp/small" "$times"
exit "${bad:-0}"
