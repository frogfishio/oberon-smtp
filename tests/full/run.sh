#!/bin/sh
# run.sh [OPTIONS OF oberon build]: build this test with its stand-ins and run it. Do `gritpack sync` first.
# The stand-ins take the place of files of the standard library, and the other tests need the real ones. So this works in a copy of the workspace
# in the folder for temporary files, and removes it at the end.
set -eu
root=$(cd "$(dirname "$0")/../.." && pwd -P); library=$root/packages/@oberon/stdlib
[ -d "$library/src" ] || { echo 'run.sh: there is no packages/@oberon/stdlib. Run gritpack sync first.' >&2; exit 2; }
top=$(mktemp -d "${TMPDIR:-/tmp}/full-XXXXXX"); trap 'rm -rf "$top"' EXIT; trap 'exit 1' HUP INT TERM
cd "$root"; for f in * ; do case $f in packages|build|gritpack.lock) ;; *) cp -R "$f" "$top/" ;; esac; done
member() { printf '\n[[members]]\npath = "%s"\nadapter = "native"\nrole = "tooling"\n' "$1" >>"$top/gritpack-workspace.toml"; }
# All packages become members, because the others need the standard library too, and only find it here if they are members themselves.
mkdir -p "$top/near"
for p in packages/@oberon/*; do n=$(basename "$p"); cp -RL "$p" "$top/near/$n"; member "near/$n"; done
member tests/full; chmod -R u+w "$top/near"; cp -R tests/full/provider/. "$top/near/stdlib/src/"
cd "$top"
gritpack sync >sync.log 2>&1 || { cat sync.log >&2; exit 1; }
oberon build --member tests/full "$@" -o "$top/full" && "$top/full"
