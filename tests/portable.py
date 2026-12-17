"""Run the real desktop binary in a clean folder without starting or touching the game."""
from pathlib import Path
import os
import shutil
import subprocess
import tempfile

base = Path.cwd()
exe = 'Palworld-Duo-v05.1.exe'
dll = 'PalDuoLua53.dll'
binary = (base / exe).read_bytes()
for text in ('Cheat Engine\\', 'lua53-64.dll'):
    for codec in ('utf-8', 'utf-16-le'):
        assert text.encode(codec) not in binary

with tempfile.TemporaryDirectory(dir=base, prefix='便携测试 ') as folder:
    root = Path(folder)
    shutil.copy2(base / exe, root / exe)
    env = dict(os.environ, PATH=str(Path(os.environ['SystemRoot']) / 'System32'))

    def check(expected):
        # The working directory has a valid DLL. It must never override the EXE directory.
        proc = subprocess.run([str(root / exe), '--check-runtime'], env=env, cwd=base, timeout=15)
        assert proc.returncode == expected, (expected, proc.returncode)

    check(2)
    (root / dll).write_bytes(b'invalid')
    check(3)
    shutil.copy2(base / dll, root / dll)
    check(0)
print('PASS portable EXE: no CE path, missing DLL, damaged DLL, bundled Lua and embedded script')
