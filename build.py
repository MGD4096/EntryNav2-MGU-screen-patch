"""Builds dist/MguDisplay and dist/MguDisplay.tar (WSL: python3 build.py). The package holds no file of BMW, only the changed bytes.
Needs BMW's files and our finished versions of them, made in PanelEntryEvo and LayerScale (their README), and the program PanelEntryEvo/m4mgu."""
import hashlib, os, shutil, tarfile
D = os.path.dirname(os.path.abspath(__file__)); T = D + '/..'; O = D + '/dist/MguDisplay'
PARTS = [  # patch, path on the unit, from, to
    ('panel', '/lib/modules/3.12.25-FR21.0/kernel/drivers/video/omap2/displays-new/panel-entryevo.ko', 'PanelEntryEvo/car/panel-entryevo.ko.orig', 'PanelEntryEvo/car/panel-t4.ko'),
    ('videoapp', '/usr/local/bin/videoapp', 'PanelEntryEvo/car/videoapp', 'LayerScale/car/videoapp.1920cam'),
    ('videoapp-1', '/usr/local/bin/videoapp', 'PanelEntryEvo/car/videoapp.1920', 'LayerScale/car/videoapp.1920cam'),
    ('map', '/opt/navi/EBNavi/libBusinessLogic.so', 'LayerScale/car/lib.orig', 'LayerScale/car/libBusinessLogic.so.1920')]
SUMS = {  # the versions tested in the car
    'panel': ('fe5ae4694295e29b20eaed8eb60681f9', '37f8f2d70bfa78c4729a70f556824905'), 'videoapp': ('1348663ba495f5efd53e90360cee5931', 'f5295429933a914f69c091e70cfad7e3'),
    'videoapp-1': ('2a40230fefbbcb6542811dec82ee695a', 'f5295429933a914f69c091e70cfad7e3'), 'map': ('baaffb3e390f512f150b1c0874e0a07a', '166038d8cbf1d7e6e067e0074bcaefa8')}
md5 = lambda b: hashlib.md5(b).hexdigest(); octal = lambda b: ''.join('\\%03o' % x for x in b)
shutil.rmtree(D + '/dist', ignore_errors=True); os.makedirs(O)
def put(name, data):
    with open(O + '/' + name, 'wb') as f: f.write(data)
for name, path, a, b in PARTS:
    a, b = (open(T + '/' + x, 'rb').read() for x in (a, b)); assert (md5(a), md5(b)) == SUMS[name] and len(a) == len(b), name
    diff = [i for i in range(len(a)) if a[i] != b[i]] if len(a) < 1 << 20 else [i + k for i in range(0, len(a), 4096) if a[i:i + 4096] != b[i:i + 4096] for k in range(len(a[i:i + 4096])) if a[i + k] != b[i + k]]
    runs = []
    for i in diff:
        if runs and i - runs[-1][1] <= 6 and i - runs[-1][0] < 60: runs[-1][1] = i + 1
        else: runs.append([i, i + 1])
    put(name + '.patch', ('file %s\nfrom %s\nto %s\n' % (path, md5(a), md5(b)) + ''.join('%d %d %s %s\n' % (s, e - s, octal(a[s:e]), octal(b[s:e])) for s, e in runs)).encode())
    print(name, len(diff), 'bytes in', len(runs), 'pieces')
for n in ('common.sh', 'install.sh', 'uninstall.sh', 'status.sh'): put(n, open(D + '/package/' + n, 'rb').read().replace(b'\r\n', b'\n'))
prog = open(T + '/PanelEntryEvo/m4mgu', 'rb').read(); auto = open(T + '/PanelEntryEvo/m4auto.sh', 'rb').read(); assert md5(prog) == '5f5583a9c3befd5ad555066118247e4b' and md5(prog).encode() in auto
put('m4mgu', prog); put('m4auto.sh', auto); put('README.txt', open(D + '/package/README.txt', 'rb').read().replace(b'\r\n', b'\n'))
put('FILES', ''.join('%s  %s\n' % (md5(open(O + '/' + n, 'rb').read()), n) for n in sorted(os.listdir(O))).encode())
def meta(t): t.uid = t.gid = 0; t.uname = t.gname = 'root'; t.mode = 0o755 if t.isdir() or t.name.endswith(('.sh', 'm4mgu')) else 0o644; return t
with tarfile.open(D + '/dist/MguDisplay.tar', 'w', format=tarfile.USTAR_FORMAT) as t: t.add(O, 'MguDisplay', filter=meta)
print(md5(open(D + '/dist/MguDisplay.tar', 'rb').read()), os.path.getsize(D + '/dist/MguDisplay.tar'), 'MguDisplay.tar')
