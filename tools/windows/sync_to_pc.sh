#!/bin/bash
# Copies the repo (without .git and build trees) to the Windows PC (ssh alias windowspc) as C:\Github\GMUSB.
#     bash tools/windows/sync_to_pc.sh
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TAR="/tmp/gmusb_sync.tar"
(cd "$ROOT/.." && tar cf "$TAR" --exclude=GMUSB/.git --exclude='GMUSB/source/GMUSB_gml/extensions/GMUSB/source/out' "$(basename "$ROOT")")
scp -q "$TAR" windowspc:C:/Github/gmusb_sync.tar
ssh -o BatchMode=yes windowspc 'cd /d C:\Github && (if exist GMUSB\source\GMUSB_gml\extensions\GMUSB\source\out move GMUSB\source\GMUSB_gml\extensions\GMUSB\source\out gmusb_out_keep >nul) & (if exist GMUSB rmdir /s /q GMUSB) & tar xf gmusb_sync.tar && del gmusb_sync.tar && (if exist gmusb_out_keep move gmusb_out_keep GMUSB\source\GMUSB_gml\extensions\GMUSB\source\out >nul) & echo synced'
rm -f "$TAR"
