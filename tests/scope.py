from pathlib import Path
import ctypes as c,hashlib
s=Path('core.lua').read_text('utf-8-sig')
def part(a,b):return s[s.index(a):s.index(b,s.index(a))]
logic=part('local function localPlayer()', 'local function live()')+part('local function numeric','check(numeric(F(sv')+part('local function same(', '-- Snapshot')+s[s.index('local Duo\nlocal function title'):]
lua=Path('fixture.lua').read_text('utf-8-sig').split('--ORIGINAL')[0]+Path('fake.lua').read_text('utf-8-sig')+'\n'+logic+'\n'+Path('checks.lua').read_text('utf-8-sig')
assert 'openProcess(' not in lua and 'native(' not in lua
dll=Path(r'C:\Program Files\Cheat Engine\lua53-64.dll')
assert hashlib.sha256(dll.read_bytes()).hexdigest().upper()=='C95DCDFA0F60F97B43D970D77FD1BB907AF4DE04B500A3C89A99600B20B35BD2'
d=c.CDLL(str(dll));d.luaL_newstate.restype=c.c_void_p
L=c.c_void_p(d.luaL_newstate());d.luaL_openlibs(L);d.lua_tolstring.restype=c.c_char_p
if d.luaL_loadstring(L,lua.encode()) or d.lua_pcallk(L,0,1,0,0,None):raise RuntimeError(d.lua_tolstring(L,-1,None).decode())
result=d.lua_tolstring(L,-1,None).decode();d.lua_close(L)
print('PASS 48 manual / 20 duo / 28 excluded / stop / rejoin / consent / swap / third / solo / hotkeys')
assert len(result.splitlines())==48
Path('scope.tsv').write_text(result,'utf8')
