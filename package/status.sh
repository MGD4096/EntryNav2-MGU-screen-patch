#!/bin/sh
# MguDisplay: what is installed, and what the service did at the last start. Reads only.
ME=status; case "$0" in */*) d=${0%/*} ;; *) d=. ;; esac; [ -f "$d/common.sh" ] || { echo "status: ERROR: common.sh is missing, copy the whole folder" >&2; exit 1; }; . "$d/common.sh"
for x in $ALL; do part $x; state; case $STATE in ours) t="MGU version" ;; bmw) t="BMW's file" ;; older) t="an earlier MGU version, run install.sh" ;; none) t="no such file" ;; *) t="UNKNOWN version $(sum "$F")" ;; esac; echo "$x: $t"; done
echo "m4auto:"; auto status | sed 's/^/  /'
