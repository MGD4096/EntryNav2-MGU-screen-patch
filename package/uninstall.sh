#!/bin/sh
# MguDisplay: puts BMW's files back and removes the service. On the unit: cd /tmp/MguDisplay && sh uninstall.sh
#     sh uninstall.sh map          only the map (or: videoapp)
# Needed before another display (the 8.8") is used again; code that display's values then. Nothing is restarted.
ME=uninstall; case "$0" in */*) d=${0%/*} ;; *) d=. ;; esac; [ -f "$d/common.sh" ] || { echo "uninstall: ERROR: common.sh is missing, copy the whole folder" >&2; exit 1; }; . "$d/common.sh"
case ${1:-} in '') list=$ALL ;; map|videoapp) list=$1 ;; *) die "use: sh uninstall.sh [map|videoapp]" ;; esac
check_package
todo=""; need=2048
for x in $list; do
    part $x; state
    case $STATE in
    ours|older) todo="$todo $x"; k=$(kb "$F"); need=$((need + k)) ;;
    bmw) say "$x: is BMW's file" ;;
    *) say "$x: another version ($STATE), left as it is" ;;
    esac
done
if [ -n "$todo" ]; then
    part panel; free=$(free_kb "${F%/*}"); [ "${free:-0}" -gt $need ] || die "only ${free:-0} KB free on the system partition, $need needed (nothing changed)"
    rw || die "the system partition cannot be made writable (nothing changed)"
    trap 'clean; ro' 0
    for x in $todo; do part $x; state; prepare uninstall || die "$x could not be prepared (nothing changed)"; done
    for x in $todo; do
        part $x; mv -f "$F.new" "$F" && sync && [ "$(sum "$F")" = "$BMW" ] || die "$x could not be replaced"
        for b in "$F.orig" "$F.before"; do case $(sum "$b") in "$BMW"|2a40230fefbbcb6542811dec82ee695a) rm -f "$b" ;; esac; done   # copies the first scripts left
        say "$x: BMW's file is back"
    done
    trap - 0; ro
fi
if [ -z "${1:-}" ]; then out=$(auto uninstall) || die "$out"; say "m4auto: removed"; fi
say "DONE. Nothing was restarted: restart the unit yourself (reboot)."
