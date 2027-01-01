from scope import *
import subprocess,xml.etree.ElementTree as ET
base='Palworld_1.1_2026-12-31_v05.2'
def read(f):return Path(f).read_text('utf-8-sig')
assert read('embedded.lua')==read('desktop.lua')+'\n'+s
assert s in ET.parse(base+'.CT').find('.//AssemblerScript').text
app=read('desktop.lua')+'\n'+read('fixture.lua').split('--ORIGINAL')[0]+read('fake.lua').split('local controls={}')[0]+'\n'+logic+"""
changeGuest=function() M[conn+12]=999 end
changeHost=function() M[par+0xcb]=7 end
probe=function(dt) now=now+dt tick() end
"""
assert 'openProcess(pid) end' not in app and 'native("connect"' not in app
Path('mockdesktop.lua').write_text(app,'utf8')
cs=read('compile.cs')
harness=r'''
 static void Must(bool x,string why){if(!x)throw new Exception(why);}
 void Verify(){
  Must(!connected && handle==P.Zero && L==P.Zero && pid==0 && controls.ContainsKey("connect"),"manual");
  using(var f=new FileStream("Palworld-Duo-v05.2.exe",FileMode.Open,FileAccess.Read))
  using(var r=new StreamReader(Assembly.Load(File.ReadAllBytes(f.Name)).GetManifestResourceStream("daily")))
   Must(r.ReadToEnd()==File.ReadAllText("embedded.lua"),"embedded resource");
  ClickAction("connect");
  Must(connected && handle==P.Zero && pid==0,notice.Text);
  timer.Stop();
  for(int n=1;n<=48;n++)Must(controls.ContainsKey("b"+n),"missing "+n);
  Must(!controls["bDuo"].Enabled,"initial");
  Run("probe(0) probe(1300)");
  Must(controls["consent"].Enabled && !controls["bDuo"].Enabled,"consent");
  ((CheckBox)controls["consent"]).Checked=true;
  Run("probe(100)");
  Must(controls["bDuo"].Enabled,"arm");
  ClickAction("bDuo");ClickAction("b1");Run("probe(100)");
  Must(controls["b1"].Text.StartsWith("●双"),controls["status"].Text);
  ClickAction("off");Run("probe(100)");
  Must(!controls["b1"].Text.StartsWith("●") && !controls["bDuo"].Text.StartsWith("●"),"clear");
  ClickAction("disconnect");
  Must(!connected && handle==P.Zero && controls.ContainsKey("connect"),"detached");
  Must(!notice.Text.Contains("重进"),"false warning");
  ClickAction("connect"); timer.Stop(); Run("probe(0) probe(1300)");
  ((CheckBox)controls["consent"]).Checked=true;
  Run("probe(100)"); ClickAction("bDuo"); ClickAction("b1");
  Run("changeGuest() changeHost()"); ClickAction("disconnect");
  Must(notice.Text.Contains("房主 1 处") && notice.Text.Contains("同伴 2 处") && notice.Text.Contains("双方重进"),notice.Text);
 }
 [STAThread]static int Main(){
  try{SetProcessDPIAware();Application.EnableVisualStyles();using(var d=new Daily())d.Verify();return 0;}
  catch(Exception e){File.WriteAllText("test-failure.txt",e.ToString());return 1;}
 }
'''
cs=cs[:cs.index(' [STAThread]static void Main()')]+harness+cs[cs.index(' [DllImport("user32.dll")] static extern bool RegisterHotKey'):]
cs=cs.replace('Directory.CreateDirectory(dir);','').replace('handle=OpenProcess(0x100000|0x10|0x20|0x8,false,pid);','throw new Exception("no connection");')
Path('win_test.cs').write_text(cs,'utf-8-sig')
subprocess.run([r'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe','/nologo','/target:winexe','/platform:x64','/out:OfflineUI.exe','/resource:mockdesktop.lua,daily','/r:System.Drawing.dll','/r:System.Windows.Forms.dll','win_test.cs'],check=True)
r=subprocess.run([str(Path('OfflineUI.exe').resolve())],timeout=15)
if r.returncode:raise RuntimeError(read('test-failure.txt'))
print('PASS WinForms desktop offline / actual embedded production Lua equals CT core / consent / toggle / off / disconnect')
