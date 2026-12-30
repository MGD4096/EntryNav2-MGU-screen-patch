# Shared by install.sh, uninstall.sh and status.sh of MguDisplay (EntryNav2, BusyBox sh). Not to be run by itself.
# MGU_ROOT (a folder standing in for /) and MGU_MOUNT are for the host test (tests/install_test.sh).
ROOT=${MGU_ROOT:-}; MOUNT=${MGU_MOUNT:-mount}
export PATH=/bin:/sbin:/usr/bin:/usr/sbin:/usr/local/bin:$PATH
case "$0" in */*) here=${0%/*} ;; *) here=. ;; esac
here=$(cd "$here" && pwd)
ALL="panel videoapp map"                       # the changed files, see <name>*.patch
sum() { md5sum "$1" 2>/dev/null | cut -d' ' -f1; }
say() { echo "$ME: $*"; }
die() { echo "$ME: ERROR: $*" >&2; exit 1; }

# A patch file: "file <path>", "from <md5>", "to <md5>", then "<offset> <bytes> <old> <new>", the bytes as \ooo for printf.
# <name>.patch = from BMW's file; <name>-N.patch = from an earlier version of ours. Both end in the same file.
head_of() { sed -n "s/^$2 //p" "$here/$1.patch"; }
part() { # NAME, F = the file on the unit, BMW and OURS = md5 sums
    NAME=$1; F=$ROOT$(head_of $1 file); BMW=$(head_of $1 from); OURS=$(head_of $1 to)
    [ "$F" != "$ROOT" ] && [ -n "$BMW" ] && [ -n "$OURS" ] || die "$1.patch is damaged"
}
state() { # STATE = ours, bmw, older (OLDER = its patch), none or unknown
    s=$(sum "$F"); OLDER=""
    case $s in "$OURS") STATE=ours ;; "$BMW") STATE=bmw ;; '') STATE=none ;;
    *) STATE=unknown; for p in "$here/$NAME"-*.patch; do
           [ -f "$p" ] || continue; p=${p##*/}; p=${p%.patch}; [ "$(head_of $p from)" != "$s" ] || { STATE=older; OLDER=$p; }
       done ;;
    esac
}
# A small BusyBox may know no conv=notrunc; its dd does not cut a file that the shell opened (1<>). The md5 check follows in any case
NOTRUNC=no; echo a | dd of=/dev/null bs=1 conv=notrunc 2>/dev/null && NOTRUNC=yes
apply() { # patch, column of the bytes to write (3 = old, 4 = new), file: writes them
    while read -r off len old new; do
        case $off in file|from|to|'') continue ;; esac
        [ $2 = 4 ] || new=$old
        if [ $NOTRUNC = yes ]; then printf "$new" | dd of="$3" bs=1 seek=$off conv=notrunc 2>/dev/null || return 1
        else printf "$new" | dd bs=1 seek=$off 2>/dev/null 1<>"$3" || return 1; fi
    done <"$here/$1.patch"
}
prepare() { # install or uninstall: F.new = the wanted file, checked by its sum. The file in use is not touched
    rm -f "$F.new"; cp -p "$F" "$F.new" || return 1
    if [ $STATE = older ]; then apply $OLDER 4 "$F.new" || return 1; [ "$(sum "$F.new")" = "$OURS" ] || return 1; fi
    if [ $1 = install ]; then want=$OURS; [ $STATE = older ] || apply $NAME 4 "$F.new" || return 1
    else want=$BMW; apply $NAME 3 "$F.new" || return 1; fi
    sync; [ "$(sum "$F.new")" = "$want" ]
}
free_kb() { df -Pk "$1" 2>/dev/null | tail -n 1 | awk '{print $4}'; }
kb() { set -- $(ls -l "$1"); echo $(($5 / 1024 + 1)); }
rw() { $MOUNT -o remount,rw /; }
ro() { sync; $MOUNT -o remount,ro / || say "note: the system partition stays writable until the restart"; }
clean() { for x in $ALL; do part $x; rm -f "$F.new"; done; }
auto() { ROOT=$ROOT MOUNT=$MOUNT sh "$here/m4auto.sh" "$@"; }
auto_on() { auto status | grep -q '^installed: yes'; }
check_package() { # FILES = "<md5>  <name>" for every file; without md5sum -c, which a small BusyBox may not know
    n=0
    while read -r m f; do [ "$(sum "$here/$f")" = "$m" ] || die "$f is missing or damaged, copy the package again (nothing changed)"; n=$((n + 1)); done <"$here/FILES"
    [ $n -ge 11 ] || die "FILES is damaged, copy the package again (nothing changed)"
}
