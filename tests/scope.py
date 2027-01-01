from pathlib import Path
from offline_lua import run
s=Path('core.lua').read_text('utf-8-sig')
def part(a,b):return s[s.index(a):s.index(b,s.index(a))]
logic=part('local function localPlayer()', 'local function live()')+part('local function numeric','check(numeric(F(sv')+part('local function same(', '-- Snapshot')+s[s.index('local Duo\n'):]
lua=Path('fixture.lua').read_text('utf-8-sig').split('--ORIGINAL')[0]+Path('fake.lua').read_text('utf-8-sig')+'\n'+logic+'\n'+Path('checks.lua').read_text('utf-8-sig')
assert 'openProcess(' not in lua and 'native(' not in lua
result=run(lua)
print('PASS 48 manual / 20 duo / 28 excluded / stop / rejoin / consent / swap / third / solo / hotkeys')
assert len(result.splitlines())==48
Path('scope.tsv').write_text(result,'utf8')
