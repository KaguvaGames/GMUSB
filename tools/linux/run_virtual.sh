#!/bin/bash
# GMUSB autotest on Linux with the virtual USB device (the game is already in ~/run/<name>: see README.md, Autotest).
#     bash tools/linux/run_virtual.sh <name> [norule]
# Uses sudo for the kernel's vhci_hcd module and a temporary udev rule in /run; both are gone afterwards.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; NAME=$1; RULE=/run/udev/rules.d/70-gmusb-test.rules; LOADED=
cleanup() {
    sudo -n pkill -TERM -f "virtual_usb.py --seconds"; sleep 1
    sudo -n rm -f $RULE; sudo -n udevadm control --reload
    [ -n "$LOADED" ] && sudo -n modprobe -r vhci_hcd
}
trap cleanup EXIT
if [ "${2:-}" != norule ]; then
    sudo -n mkdir -p /run/udev/rules.d; sudo -n cp "$HERE/70-gmusb-test.rules" $RULE; sudo -n udevadm control --reload
fi
lsmod | grep -q ^vhci_hcd || { sudo -n modprobe vhci_hcd || exit 1; LOADED=1; }
sudo -n python3 "$HERE/virtual_usb.py" --seconds 150 > /tmp/gmusb_virtual.log 2>&1 </dev/null &
sleep 3
LXRUN_TIMEOUT=${LXRUN_TIMEOUT:-120} lxrun "$NAME"
echo "== the virtual device saw"; cat /tmp/gmusb_virtual.log
