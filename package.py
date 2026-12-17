"""Package only the tested desktop application, runtime, CT and end-user documents."""
from pathlib import Path
import hashlib
import subprocess
import zipfile

project = Path(__file__).resolve().parent
build = project / 'build'
dest = project / 'dist' / 'v05.1'
dest.mkdir(parents=True, exist_ok=True)
exe = 'Palworld-Duo-v05.1.exe'
ct = 'Palworld_1.1_2026-12-17_v05.CT'
subprocess.run([str(build / exe), '--check-runtime'], check=True, timeout=15)
payload = {name: (build / name).read_bytes() for name in (
    exe, 'PalDuoLua53.dll', 'LICENSE-Lua.txt', ct
)}
if b'Permission is hereby granted' not in payload['LICENSE-Lua.txt']:
    raise ValueError('Missing Lua license')
for src, name in [('offline.html', '双人使用说明与48项快捷键.html'),
                  ('QUICKSTART.txt', '快速入门.txt'), ('TESTING.md', '验证记录.md')]:
    content = (project / 'docs' / src).read_text('utf-8-sig')
    if src == 'TESTING.md':
        content = content.replace('[使用说明](USAGE.md) · [快捷键](HOTKEYS.md)',
                                  '使用说明与快捷键见同目录 HTML。')
    payload[name] = content.replace('\n', '\r\n').encode('utf-8-sig')

bundle = dest / "Palworld-Duo-Helper-v05.1-win-x64.zip"
with zipfile.ZipFile(bundle, 'w', compression=zipfile.ZIP_DEFLATED) as archive:
    for name, data in payload.items():
        archive.writestr(name, data)
with zipfile.ZipFile(bundle) as archive:
    if archive.testzip() is not None or {k: archive.read(k) for k in archive.namelist()} != payload:
        raise ValueError('ZIP verification failed')

def checksum(name, data):
    return f'{hashlib.sha256(data).hexdigest()}  {name}\n'

sums = checksum(bundle.name, bundle.read_bytes())
sums += ''.join(checksum(k, v) for k, v in payload.items())
(dest / 'SHA256SUMS.txt').write_bytes(sums.encode('utf8'))
print(sums)
