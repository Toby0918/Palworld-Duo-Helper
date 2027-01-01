"""Test release validation on disposable copies of this build."""
from pathlib import Path
import hashlib
import shutil
import subprocess
import sys
import tempfile
import zipfile

project = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    build = root / 'build'
    build.mkdir()
    shutil.copytree(project / 'docs', root / 'docs')
    shutil.copy2(project / 'package.py', root)
    for name in ('Palworld-Duo-v05.2.exe', 'PalDuoLua53.dll', 'LICENSE-Lua.txt',
                 'artifacts.json', 'core.lua', 'Palworld_1.1_2026-12-31_v05.2.CT'):
        shutil.copy2(project / 'build' / name, build)
    ct = next(build.glob('*.CT'))
    original = ct.read_bytes()
    cmd = [sys.executable, '-X', 'utf8', 'package.py']
    subprocess.run(cmd, cwd=root, check=True, stdout=subprocess.PIPE)
    dest = root / 'dist' / 'v05.2'
    bundle = next(dest.glob('*.zip'))
    sums = dest / 'SHA256SUMS.txt'
    with zipfile.ZipFile(bundle) as z:
        assert z.testzip() is None and z.read(ct.name) == original
        for line in sums.read_text('utf8').splitlines():
            digest, name = line.split('  ', 1)
            data = bundle.read_bytes() if name == bundle.name else z.read(name)
            assert hashlib.sha256(data).hexdigest() == digest
    before = bundle.read_bytes(), sums.read_bytes()
    for bad in (b'', b'<broken', b'<CheatTable/>',
                original.replace(b'-- Palworld Steam', b'-- changed core'),
                original + b' '):
        assert bad != original
        ct.write_bytes(bad)
        result = subprocess.run(cmd, cwd=root, capture_output=True)
        assert result.returncode != 0
        assert before == (bundle.read_bytes(), sums.read_bytes())
print('PASS package, checksums, five invalid CT cases and previous release preservation')
