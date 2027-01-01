"""Exercise the production ZIP writer without reading any real saves."""
from pathlib import Path
import tempfile
import zipfile

from offline_lua import run

core = Path('core.lua').read_text('utf-8-sig')
writer = core[core.index('local function ensureBackupDir'):core.index('local function saveFolder')]
writer += core[core.index('local crcT='):core.index('local Duo\n')]
limit = 64 * 1024 * 1024

with tempfile.TemporaryDirectory(dir='.') as tmp:
    root = Path(tmp)
    dest = root / 'CE-Solo-Backups'
    archive = dest / 'PalDaily05-demo-auto1.zip'
    calls = []

    def mkdir(_):
        calls.append(True)
        dest.mkdir(exist_ok=True)
        return 0

    def snapshot(names, deny=False):
        # Relative ASCII paths keep the simulated CT environment isolated.
        setup = """
local home='%s/'
local backupDir=home..'CE-Solo-Backups/'
local ready=%s
local function check(x,msg) assert(x,msg) return x end
local function fileExists(p)
 local f=io.open(p,'rb')
 if f then f:close() return true end
 return false
end
local function getDirectoryList() return ready and {backupDir} or {} end
local function getAddressSafe(name,localOnly)
 assert(name=='kernel32.CreateDirectoryW' and localOnly)
 return 1
end
local function executeCodeLocalEx(id,arg,attr)
 assert(id==1 and arg.type==4 and arg.value==backupDir:sub(1,-2) and attr==0)
 if not %s then mockMkdir() ready=true end
end
local function saveFolder() return home end
local function paths() return {%s} end
""" % (root.name, str(dest.exists()).lower(), str(deny).lower(), ','.join(map(repr,names)))
        return run(setup + writer + """
local job=coroutine.create(function() return snapshot('demo','auto1',function() return true end) end)
repeat
 local ok,msg=coroutine.resume(job)
 if not ok then return msg end
until coroutine.status(job)=='dead'
return 'ok'
""", mkdir)

    assert '备份目录不可用' in snapshot([], deny=True)
    for size, names in [(limit-1, ['a.sav', 'b.sav', 'file.sav']),
                        (limit, ['long-player-name.sav', 'b.sav', 'a.sav'])]:
        for i, name in enumerate(names):
            (root / name).write_bytes(bytes([i+1]) * (size-2 if name=='a.sav' else 1))
        result = snapshot(names)
        assert result == 'ok', result
        with zipfile.ZipFile(archive) as z:
            assert z.namelist() == names and z.testzip() is None
            for name in names:
                assert z.read(name) == (root / name).read_bytes()
    before = archive.read_bytes()
    (root / 'a.sav').write_bytes(bytes(limit-1))
    assert '超过 64 MiB' in snapshot(names)
    assert archive.read_bytes() == before and len(calls) == 1
print('PASS first backup, directory error, 64 MiB -1/0/+1, CRC and old archive')
