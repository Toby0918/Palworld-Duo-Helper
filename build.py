"""Build v05.2 locally with the Windows x64 .NET compiler and upstream Lua."""
import argparse
import ctypes as c
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET

parser = argparse.ArgumentParser()
parser.add_argument('--test', action='store_true', help='run the offline model and WinForms tests')
opts = parser.parse_args()
if sys.platform != 'win32' or c.sizeof(c.c_void_p) != 8 or not __debug__:
    raise SystemExit('Use 64-bit Python for Windows with assertions enabled.')
from lua_runtime import build_runtime
project = Path(__file__).resolve().parent
out = project / 'build'
out.mkdir(exist_ok=True)
lua = build_runtime(out)
runtime_hash = hashlib.sha256(lua.read_bytes()).hexdigest().upper()
for name in ('App.cs', 'core.lua', 'desktop.lua', 'keys.cs', 'pal.ico'):
    shutil.copyfile(project / 'src' / name, out / name)
os.chdir(out)

def read(p):return Path(p).read_text('utf-8-sig')
s=read('core.lua')

base='Palworld_1.1_2026-12-31_v05.2'
ct=base+'.CT'
dll=c.CDLL(str(lua))
dll.luaL_newstate.restype=c.c_void_p
L=c.c_void_p(dll.luaL_newstate())
dll.lua_tolstring.restype=c.c_char_p
def syntax(s):
 if dll.luaL_loadstring(L,s.encode('utf-8')):raise ValueError(dll.lua_tolstring(L,-1,None))
syntax(s)
app=read('desktop.lua')+'\n'+s
syntax(app)
Path('embedded.lua').write_text(app,'utf8')
root=ET.Element('CheatTable',CheatEngineTableVersion='45')
entries=ET.SubElement(root,'CheatEntries')
def entry(i,title,code=''):
 e=ET.SubElement(entries,'CheatEntry')
 ET.SubElement(e,'ID').text=str(i)
 ET.SubElement(e,'Description').text='"'+title+'"'
 if code:
  ET.SubElement(e,'VariableType').text='Auto Assembler Script'
  ET.SubElement(e,'AssemblerScript').text=code
 else:ET.SubElement(e,'GroupHeader').text='1'
main="""if PalSolo11 and PalSolo11.form then PalSolo11.form.close() end
local function launch()
"""+s+"""
end
local ok,msg=pcall(launch)
if not ok then showMessage('未连接  /  '..tostring(msg)) end
"""
syntax(main)
entry(101,'▶   手动连接游戏    |    先进入自己创建的世界并下坐骑，勾选此行打开助手',"""[ENABLE]
{$lua}
if syntaxcheck then return end
"""+main+"""
{$asm}
[DISABLE]
{$lua}
if syntaxcheck then return end
if PalSolo11 and PalSolo11.form then PalSolo11.form.close() end
{$asm}
""")
entry(102,'Steam 1.1.0.106683    /    不要与桌面助手或其他修改表同时连接')
entry(103,'Ctrl + F10   常用开关      /      Ctrl + F12   全部关闭      /      取消第一行勾选关闭面板')
entry(104,'v05.2 双人测试版，仅限单人或私人房主和一位同伴，部分效果影响全房。标有写入的项目和获得的物品可能保存。切换世界前请先关闭。')
ET.SubElement(root,'UserdefinedSymbols')
ET.indent(root)
ET.ElementTree(root).write(ct,encoding='utf-8',xml_declaration=True)
assert s in ET.parse(ct).find('.//AssemblerScript').text and ET.parse(ct).find('.//LuaScript') is None
exe='Palworld-Duo-v05.2.exe'
cs=read('App.cs').replace('// KEY_INSERT',read('keys.cs'))
cs=cs.replace('LUA_BUILD_SHA256',runtime_hash)
Path('compile.cs').write_text(cs,encoding='utf-8-sig')
args=[r'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe','/nologo','/target:winexe','/platform:x64','/optimize+','/out:'+exe,'/resource:embedded.lua,daily','/r:System.Drawing.dll','/r:System.Windows.Forms.dll']
if Path('pal.ico').exists():args+=['/win32icon:pal.ico']
subprocess.run(args+['compile.cs'],check=True)
subprocess.run([str(out / exe), '--check-runtime'], check=True, timeout=15)
print('OK Lua, Win64, CT manual',exe)
dll.lua_close(L)
# Bind the exact CT and desktop binary produced by this successful build.
Path('artifacts.json').write_text(json.dumps({
    name: hashlib.sha256(Path(name).read_bytes()).hexdigest()
    for name in (exe, ct)
}), encoding='ascii')
if opts.test:
    for name in ('fixture.lua', 'checks.lua', 'fake.lua', 'scope.py', 'offline_lua.py', 'win_test.py', 'portable.py'):
        shutil.copyfile(project / 'tests' / name, out / name)
    for script in ('win_test.py', 'portable.py'):
        subprocess.run([sys.executable, '-B', '-X', 'utf8', script], check=True)
    for test in ('packaging_check.py', 'backup_check.py', 'docs_check.py'):
        subprocess.run([sys.executable, '-B', '-X', 'utf8', project / 'tests' / test], check=True)
