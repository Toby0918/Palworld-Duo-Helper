"""Package only the tested desktop application, runtime, CT and end-user documents."""
from pathlib import Path
import hashlib
import json
import io
import xml.etree.ElementTree as ET
import subprocess
import zipfile

project = Path(__file__).resolve().parent
build = project / 'build'
dest = project / 'dist' / 'v05.2'
dest.mkdir(parents=True, exist_ok=True)
exe = 'Palworld-Duo-v05.2.exe'
ct = 'Palworld_1.1_2026-12-31_v05.2.CT'
subprocess.run([str(build / exe), '--check-runtime'], check=True, timeout=15)
payload = {name: (build / name).read_bytes() for name in (
    exe, 'PalDuoLua53.dll', 'LICENSE-Lua.txt', ct
)}
entry = ET.fromstring(payload[ct]).find("./CheatEntries/CheatEntry[ID='101']/AssemblerScript")
core = (build / 'core.lua').read_text('utf-8-sig')
if entry is None or not core.strip() or core not in (entry.text or ''):
    raise ValueError('CT entry 101 missing or core mismatch')
manifest = json.loads((build / 'artifacts.json').read_text('ascii'))
for name in (exe, ct):
    if hashlib.sha256(payload[name]).hexdigest() != manifest[name]:
        raise ValueError(f'{name} does not match this build')
if b'Permission is hereby granted' not in payload['LICENSE-Lua.txt']:
    raise ValueError('Missing Lua license')
for src, name in [('offline.html', '双人使用说明与48项快捷键.html'),
                  ('QUICKSTART.txt', '快速入门.txt'), ('TESTING.md', '验证记录.md')]:
    content = (project / 'docs' / src).read_text('utf-8-sig')
    if src == 'TESTING.md':
        content = content.replace('[使用说明](USAGE.md) · [快捷键](HOTKEYS.md)',
                                  '使用说明与快捷键见同目录 HTML。')
    payload[name] = content.replace('\n', '\r\n').encode('utf-8-sig')

bundle = dest / "Palworld-Duo-Helper-v05.2-win-x64.zip"
buffer = io.BytesIO()
with zipfile.ZipFile(buffer, 'w', compression=zipfile.ZIP_DEFLATED) as archive:
    for name, data in payload.items():
        archive.writestr(name, data)
with zipfile.ZipFile(buffer) as archive:
    if archive.testzip() is not None or {k: archive.read(k) for k in archive.namelist()} != payload:
        raise ValueError('ZIP verification failed')

def checksum(name, data):
    return f'{hashlib.sha256(data).hexdigest()}  {name}\n'

data = buffer.getvalue()
sums = checksum(bundle.name, data)
sums += ''.join(checksum(k, v) for k, v in payload.items())
bundle.write_bytes(data)
(dest / 'SHA256SUMS.txt').write_bytes(sums.encode('utf8'))
print(sums)
