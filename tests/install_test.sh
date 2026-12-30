#!/bin/bash
# bash tests/install_test.sh [shell], after build.py: the package on a fake root. shell: dash (default) or "busybox sh"
D=$(cd "$(dirname "$0")/.." && pwd); H=$D/..; SH=${1:-dash}; T=$(mktemp -d); bad=0
K=lib/modules/3.12.25-FR21.0/kernel/drivers/video/omap2/displays-new/panel-entryevo.ko; V=usr/local/bin/videoapp; N=opt/navi/EBNavi/libBusinessLogic.so
C=$H/PanelEntryEvo/car; L=$H/LayerScale/car
cat >$T/mount <<X
#!/bin/sh
echo "\$*" >>$T/mounts; case "\$*" in *rw*) [ ! -e $T/nomount ];; esac
X
chmod +x $T/mount
bb() { [ -z "$BB" ] || { sed -i "s#^export PATH=.*#export PATH=$BB#" $T/p/MguDisplay/common.sh $T/p/MguDisplay/m4auto.sh; (cd $T/p/MguDisplay && md5sum $(cut -c35- FILES) >F2; mv F2 FILES); }; }   # BB = a folder with only the applets of BusyBox
fresh() { chmod -R u+w $T/r 2>/dev/null; rm -rf $T/r $T/p $T/b; mkdir -p $T/r/${K%/*} $T/r/${V%/*} $T/r/${N%/*} $T/r/etc/systemd/system/sysinit.target.wants $T/r/var/local $T/p
    cp $C/panel-entryevo.ko.orig $T/r/$K; cp $C/videoapp $T/r/$V; cp $L/lib.orig $T/r/$N; chmod 755 $T/r/$V; tar -xf $D/dist/MguDisplay.tar -C $T/p; : >$T/mounts; rm -f $T/nomount; bb; }
run() { s=$1; shift; (cd $T/p/MguDisplay && MGU_ROOT=$T/r MGU_MOUNT=$T/mount PATH=$PATH $SH $s.sh "$@") >$T/out 2>&1; rc=$?; }
s() { md5sum $T/r/$1 2>/dev/null | cut -c1-4; }; all() { echo "$(s $K) $(s $V) $(s $N) $([ -x $T/r/etc/m4mgu/m4mgu ] && [ -L $T/r/etc/systemd/system/sysinit.target.wants/m4mgu.service ] && echo auto || echo none) $(find $T/r -name '*.new' | wc -l) $(tail -n 1 $T/mounts | cut -d' ' -f2)"; }
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got '$2', want '$3'"; cat $T/out; bad=1; fi; }
NEW="37f8 f529 1660 auto 0 remount,ro"; OLD="fe5a 1348 baaf none 0"
fresh; run install; is "install on BMW's files" "$rc $(all)" "0 $NEW"; is "videoapp stays executable" "$(stat -c %a $T/r/$V)" 755
run install; is "again: nothing to do" "$rc $(grep -c 'nothing to do' $T/out)" "0 1"; run status; is "status" "$rc $(grep -c 'MGU version' $T/out) $(grep -c 'installed: yes' $T/out)" "0 3 1"
echo 1 >$T/r/var/local/m4auto/tries; run install; is "the counter of the service stays" "$(cat $T/r/var/local/m4auto/tries)" 1
run uninstall; is "uninstall" "$rc $(all)" "0 $OLD remount,ro"; is "nothing left" "$(find $T/r -type f | wc -l)" 3; run uninstall; is "uninstall again" "$rc $(all)" "0 $OLD remount,ro"
fresh; cp $C/panel-t4.ko $T/r/$K; cp $L/videoapp.1920cam $T/r/$V; cp $C/videoapp $T/r/$V.orig; cp $C/videoapp.1920 $T/r/$V.before; cp $L/libBusinessLogic.so.1920 $T/r/$N; cp $L/lib.orig $T/r/$N.before
(cd $H/PanelEntryEvo && ROOT=$T/r MOUNT=$T/mount $SH m4auto.sh install) >$T/out 2>&1; run install; is "this car: all there already" "$rc $(grep -c already $T/out) $(all)" "0 4 $NEW"; run uninstall; is "this car: uninstall, old copies gone" "$rc $(all) $(find $T/r -type f | wc -l)" "0 $OLD remount,ro 3"
fresh; cp $C/videoapp.1920 $T/r/$V; run install; is "from the earlier videoapp" "$rc $(all)" "0 $NEW"; fresh; cp $C/videoapp.1920 $T/r/$V; run uninstall; is "uninstall from the earlier videoapp" "$rc $(s $V)" "0 1348"
fresh; run install; run uninstall map; is "only the map back" "$rc $(all)" "0 37f8 f529 baaf auto 0 remount,ro"; run install; is "and in again" "$rc $(all)" "0 $NEW"
fresh; echo x >>$T/r/$K; k=$(s $K); run install; is "other panel module: nothing" "$rc $(all)" "1 $k 1348 baaf none 0 "
fresh; echo x >>$T/r/$N; rm $T/r/$V; k=$(s $N); run install; is "other map, no videoapp: the rest" "$rc $(all) $(grep -c SKIPPED $T/out)" "0 37f8  $k auto 0 remount,ro 2"; run uninstall; is "... and back" "$rc $(all)" "0 fe5a  $k none 0 remount,ro"
fresh; echo x >>$T/p/MguDisplay/map.patch; run install; is "damaged package" "$rc $(all)" "1 $OLD "; fresh; rm $T/p/MguDisplay/m4mgu; run install; is "incomplete package" "$rc $(all)" "1 $OLD "; fresh; rm $T/p/MguDisplay/common.sh; run install; is "no common.sh" "$rc" 1
fresh; touch $T/nomount; run install; is "partition stays read-only" "$rc $(s $K) $(s $V) $(s $N) $(find $T/r -type f | wc -l)" "1 fe5a 1348 baaf 3"
fresh; mkdir $T/r/etc/m4reset; run install; is "an old test is still installed" "$rc $(all)" "1 $OLD "
fresh; for x in $K $V $N; do echo half >$T/r/$x.new; done; run install; is "rest of a broken installation" "$rc $(all)" "0 $NEW"
tool() { # name, script: replaces a tool of the unit
    mkdir -p $T/b; printf '#!/bin/sh\n%s\n' "$2" >$T/b/$1; chmod +x $T/b/$1; sed -i "s#^export PATH=.*#export PATH=$T/b:\$PATH#" $T/p/MguDisplay/common.sh $T/p/MguDisplay/m4auto.sh; (cd $T/p/MguDisplay && md5sum $(cut -c35- FILES) >F2; mv F2 FILES); }
case $SH in dash)
fresh; tool df 'echo x; echo "/dev/x 100 90 3000 99% /"'; run install; is "no space" "$rc $(all)" "1 $OLD "
for n in 1 5 40; do fresh; tool dd "n=\$(cat $T/n 2>/dev/null || echo 0); n=\$((n+1)); echo \$n >$T/n; [ \$n != $n ] || exit 1; exec /bin/dd \"\$@\""; rm -f $T/n; run install; is "write error at piece $n: nothing changed" "$rc $(all)" "1 $OLD remount,ro"; done
fresh; run install; tool dd 'exit 1'; run uninstall; is "write error while uninstalling" "$rc $(all)" "1 $NEW" ;; esac
fresh; (cd / && MGU_ROOT=$T/r MGU_MOUNT=$T/mount $SH $T/p/MguDisplay/install.sh) >$T/out 2>&1; rc=$?; is "called from another folder" "$rc $(all)" "0 $NEW"
rm -rf $T; [ $bad = 0 ] && echo "ALL OK ($SH)" || echo "FAILED ($SH)"; exit $bad
