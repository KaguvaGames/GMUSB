#!/bin/bash
# Laptop (Git Bash): copies the repo to the Ubuntu VM (ssh ubuntuvm), builds both libraries in its 22.04 area and brings
# them back into the extension folder.     bash tools/linux/sync_build.sh
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; E=source/GMUSB_gml/extensions/GMUSB
tar cf - -C "$ROOT" --exclude=.git --exclude='*/source/out' --exclude='*/output' . | ssh -o BatchMode=yes ubuntuvm "mkdir -p ~/Github/GMUSB && tar xf - -C ~/Github/GMUSB"
ssh -o BatchMode=yes ubuntuvm "cd ~/Github/GMUSB/$E/source && (jammy cmake --preset linux-clang-x64-release && jammy cmake --build --preset linux-clang-x64-release -j2) </dev/null > ~/gmusb_build.log 2>&1; r=\$?; grep -E 'error|warning' ~/gmusb_build.log; tail -2 ~/gmusb_build.log; exit \$r"
scp -q "ubuntuvm:Github/GMUSB/$E/*.so" "$ROOT/$E/"
