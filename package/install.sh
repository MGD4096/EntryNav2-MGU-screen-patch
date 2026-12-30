#!/bin/sh
# MguDisplay: the MGU 10.25" display (LG, 1920x720) on the BMW EntryNav2 head unit. On the unit:
#     cd /tmp/MguDisplay && sh install.sh
# It changes BMW's own files on the unit byte by byte (md5 checked before and after) and adds one small service:
#     panel      the kernel module of the picture output: 1920x720 at 89.6 MHz                         needed
#     m4auto     at every start teaches the M4 (its RAM only) to keep the display alive                needed
#     videoapp   start animation and rear camera in full size                                          skipped when the unit has another version
#     map        the map of the navigation in full size                                                skipped when the unit has another version
# All or nothing: everything is checked and prepared before the first file is replaced. Nothing is restarted. Undo: sh uninstall.sh
ME=install; case "$0" in */*) d=${0%/*} ;; *) d=. ;; esac; [ -f "$d/common.sh" ] || { echo "install: ERROR: common.sh is missing, copy the whole folder" >&2; exit 1; }; . "$d/common.sh"
for t in md5sum dd sed awk df printf cp mv; do command -v $t >/dev/null 2>&1 || die "this unit has no '$t' (nothing changed)"; done
check_package

todo=""; need=2048
for x in $ALL; do
    part $x; state
    case $STATE in
    ours) say "$x: already installed" ;;
    bmw|older) todo="$todo $x"; k=$(kb "$F"); need=$((need + k)) ;;
    *)  [ $x != panel ] || die "the unit has another version of $F ($STATE $(sum "$F")): this package does not fit (nothing changed)"
        say "$x: SKIPPED, the unit has another version ($STATE)" ;;
    esac
done
had=no; if auto_on; then had=yes; say "m4auto: already installed"; fi
[ -n "$todo" ] || [ $had = no ] || { say "nothing to do"; exit 0; }
part panel; free=$(free_kb "${F%/*}"); [ "${free:-0}" -gt $need ] || die "only ${free:-0} KB free on the system partition, $need needed (nothing changed)"

# The service first: alone it does nothing visible. It goes again when a file cannot be prepared.
back() { clean; ro; trap - 0; [ $had = yes ] || auto uninstall >/dev/null; die "$1 (nothing changed)"; }
if [ $had = no ]; then out=$(auto install) || die "$out"; say "m4auto: installed"; fi
if [ -n "$todo" ]; then
    rw || { [ $had = yes ] || auto uninstall >/dev/null; die "the system partition cannot be made writable (nothing changed)"; }
    trap 'clean; ro' 0
    for x in $todo; do part $x; state; prepare install || back "$x could not be prepared"; done
    # Only renames from here on. The module last: without the rest it is of no use, the rest does no harm without it.
    for x in videoapp map panel; do
        case " $todo " in *" $x "*) part $x; mv -f "$F.new" "$F" && sync && [ "$(sum "$F")" = "$OURS" ] || die "$x could not be replaced: run sh uninstall.sh"; say "$x: installed" ;; esac
    done
    trap - 0; ro
fi
say "DONE. Nothing was restarted: restart the unit yourself (reboot)."
say "Coding (BimmerUtility, E-Sys ...): CID_DISPLAY_RES 1920x720, CID_DISPLAY_SIZE 10.25, STARTUP_TYPE animation"
