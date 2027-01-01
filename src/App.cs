using System;
using System.IO;
using System.Text;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Diagnostics;
using System.Windows.Forms;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Reflection;
using System.Security.Cryptography;
using System.Linq;
using System.Threading;
using P=System.IntPtr;
using CC=System.Runtime.InteropServices.CallingConvention;
using Timer=System.Windows.Forms.Timer;

class Daily : Form {
 const string game="Palworld-Win64-Shipping";
 const string dll="PalDuoLua53.dll";
 const string expectedLua="LUA_BUILD_SHA256";

 // Keep the checked file open until the first P/Invoke has resolved it.
 static P NewRuntime(){
  string path=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,dll);
  if(!File.Exists(path))throw new FileNotFoundException("缺少 "+dll+"，请把整个 ZIP 解压到同一文件夹。");
  using(var f=File.OpenRead(path))
  using(var sha=SHA256.Create()){
   if(BitConverter.ToString(sha.ComputeHash(f)).Replace("-","")!=expectedLua)
    throw new InvalidDataException("运行库校验失败，请重新下载并完整解压官方项目发布包。");
   P state=luaL_newstate();
   if(state==P.Zero)throw new OutOfMemoryException();
   luaL_openlibs(state);
   return state;
  }
 }

 // This path never opens the game or runs the embedded modification script.
 static int CheckRuntime(){
  P state=P.Zero;
  try{
   state=NewRuntime();
   byte[] check=Encoding.UTF8.GetBytes("assert(_VERSION=='Lua 5.3' and string.packsize('j')==8)");
   if(luaL_loadbufferx(state,check,(P)check.Length,"runtime","t")!=0 ||
      lua_pcallk(state,0,0,0,P.Zero,P.Zero)!=0)return 4;
   using(var stream=Assembly.GetExecutingAssembly().GetManifestResourceStream("daily"))
   using(var r=new BinaryReader(stream)){
    byte[] code=r.ReadBytes((int)stream.Length);
    return luaL_loadbufferx(state,code,(P)code.Length,"daily","t")==0 ? 0 : 5;
   }
  }catch(FileNotFoundException){return 2;}
  catch(InvalidDataException){return 3;}
  catch(Exception){return 6;}
  finally{if(state!=P.Zero)lua_close(state);}
 }
 static string dir=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),@"Pal\CE-Solo-Backups");
 [DllImport("kernel32.dll",SetLastError=true)] static extern P OpenProcess(int flags,bool inherit,int pid);
 [DllImport("kernel32.dll")] static extern bool CloseHandle(P h);
 [DllImport("kernel32.dll")] static extern bool ReadProcessMemory(P h,P a,byte[] data,int n,out P m);
 [DllImport("kernel32.dll")] static extern bool WriteProcessMemory(P h,P a,byte[] data,int n,out P m);
 [DllImport("kernel32.dll")] static extern int WaitForSingleObject(P h,uint ms);
 [DllImport("user32.dll")] static extern P GetForegroundWindow();
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(P h,out int pid);
 [DllImport("user32.dll")] static extern short GetAsyncKeyState(int v);
 [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
 [UnmanagedFunctionPointer(CC.Cdecl)] delegate int Bridge(P state);
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern P luaL_newstate();
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern void luaL_openlibs(P l);
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern void lua_close(P l);
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern int luaL_loadbufferx(P l,byte[] d,P n,string name,string mode);
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern int lua_pcallk(P l,int n,int r,int e,P ctx,P k);
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern long lua_tointegerx(P l,int i,P p);
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern int lua_toboolean(P l,int i);
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern P lua_tolstring(P l,int i,out P len);
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern void lua_pushboolean(P l,int val);
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern void lua_pushnil(P l);
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern P lua_pushlstring(P l,byte[] d,P n);
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern void lua_pushinteger(P l,long val);
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern void lua_pushcclosure(P l,Bridge f,int n);
 [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory)]
 [DllImport(dll,CallingConvention=CC.Cdecl)] static extern void lua_setglobal(P l,string key);
 P L,handle,addr;
 int pid;
 Bridge callback;
 readonly Dictionary<string,Control> controls=new Dictionary<string,Control>();
 readonly ToolTip tip=new ToolTip();
 readonly Timer timer=new Timer{Interval=20};
 static Color ink=Color.FromArgb(25,47,68),teal=Color.FromArgb(0,112,101), faint=Color.FromArgb(82,103,125),bg=Color.FromArgb(243,247,250),rust=Color.FromArgb(162,66,32);
 bool connected,closing,inLua,disconnect;

 double scale;
 Label notice;
 string restoreWarning;
 static byte[] Data(P l,int i){
  P len; P p=lua_tolstring(l,i,out len); if(p==P.Zero)return new byte[0];
  byte[] d=new byte[len.ToInt32()];Marshal.Copy(p,d,0,d.Length);return d;
 }
 static string Str(P l,int i){return Encoding.UTF8.GetString(Data(l,i));}
 static int Int(P l,int i){return (int)lua_tointegerx(l,i,P.Zero);}
 static void Push(P l,object v){
  if(v==null){lua_pushnil(l);return;}
  if(v is bool){lua_pushboolean(l,(bool)v?1:0);return;}
  if(v is long || v is int){lua_pushinteger(l,Convert.ToInt64(v));return;}
  byte[] bytes=v as byte[] ?? Encoding.UTF8.GetBytes((string)v);
  lua_pushlstring(l,bytes,(P)bytes.Length);
 }
 byte[] Read(long a,int n){
  if(handle==P.Zero || n<1 || n>512 || a<65536 || a>0x7fffffffffff-n)return null;
  P m; var d=new byte[n];return ReadProcessMemory(handle,(P)a,d,n,out m)&&m.ToInt64()==n?d:null;
 }
 bool Alive(){return handle!=P.Zero && WaitForSingleObject(handle,0)==258;}
 object Op(P l){
  string op=Str(l,1);
  switch(op){
   case "read":return Read(lua_tointegerx(l,2,P.Zero),Int(l,3));
   case "write":{
    long a=lua_tointegerx(l,2,P.Zero);byte[] b=Data(l,3);P m;
    if(!connected || handle==P.Zero || a<65536 || a>=0x7fffffffffff-8 || (a>=addr.ToInt64()&&a<addr.ToInt64()+0x9c96000) || (b.Length!=1&&b.Length!=2&&b.Length!=4&&b.Length!=8))return false;
    return WriteProcessMemory(handle,(P)a,b,b.Length,out m)&&m.ToInt64()==b.Length;
   }
   case "wide":{var d=Read(lua_tointegerx(l,2,P.Zero),Int(l,3));return d==null?null:Encoding.Unicode.GetString(d).TrimEnd('\0');}
   case "find":{
    if(Str(l,2)!=game+".exe")return null;
    var pp=Process.GetProcessesByName(game);
    try{
     if(pp.Length==0)throw new Exception("请先启动幻兽帕鲁，进入本机世界后再连接。");
     if(pp.Length!=1)throw new Exception("发现多个游戏进程，请只保留一个。");
     using(var mod=pp[0].MainModule){
      if(!mod.FileName.EndsWith(@"\Pal\Binaries\Win64\"+game+".exe",StringComparison.OrdinalIgnoreCase))throw new Exception("游戏路径不匹配。");
      pid=pp[0].Id;addr=mod.BaseAddress;
     }
     return pid;
    }finally{foreach(var p in pp)p.Dispose();}
   }
   case "connect":
    if(pid<=0 || pid!=Int(l,2) || handle!=P.Zero)return false;
    handle=OpenProcess(0x100000|0x10|0x20|0x8,false,pid);
    if(handle==P.Zero)throw new Exception("不能连接游戏，请确认游戏和助手的权限相同。");
    return true;
   case "pid":return Alive()?pid:0;
   case "base":return addr.ToInt64();
   case "front":int id;GetWindowThreadProcessId(GetForegroundWindow(),out id);return id;
   case "down":if((hk10 && Int(l,2)==121)||(hk12 && Int(l,2)==123))return false;return GetAsyncKeyState(Int(l,2))<0;
   case "time":return (long)(uint)Environment.TickCount;
   case "dirs":return String.Join("\n",Directory.GetDirectories(Str(l,2)));
   case "files":return String.Join("\n",Directory.GetFiles(Str(l,2),"*.sav"));
   case "exists":return File.Exists(Str(l,2));
   case "folder":Process.Start("explorer.exe","\""+dir+"\"");return true;
   case "msg":return true;
   case "create":Make(Str(l,2),Str(l,3),Int(l,4),Int(l,5),Int(l,6),Int(l,7),Str(l,8),Str(l,9));return true;
   case "get":{Control c=controls[Str(l,2)];switch(Str(l,3)){
    case "Checked":return ((CheckBox)c).Checked;
    case "Enabled":return c.Enabled;
    default:return c.Text;
   }}
   case "set":{Control c=controls[Str(l,2)];switch(Str(l,3)){
    case "Checked":((CheckBox)c).Checked=lua_toboolean(l,4)!=0;break;
    case "Enabled":c.Enabled=lua_toboolean(l,4)!=0;break;
    case "Color":c.ForeColor=ColorTranslator.FromWin32(Int(l,4));break;
    default: c.Text=Str(l,4);c.AccessibleName=c.Text;
     if(c is Button && c.Name.StartsWith("b") && c.Name!="backup"){
      bool on=c.Text.StartsWith("●"); bool pending=c.Text.StartsWith("等");
      c.BackColor=on?teal:pending?Color.FromArgb(255,236,196):Color.White;
      c.ForeColor=on?Color.White:pending?rust:ink;
     }break;
   }return true;}
   case "restoreWarning":restoreWarning=Str(l,2);return true;
   case "halt":disconnect=true;return true;
   default:throw new Exception(op);
  }
 }
 int Dispatch(P l){
  try{object result=Op(l);Push(l,true);Push(l,result);}
  catch(Exception e){Push(l,false);Push(l,e.Message);}
  return 2;
 }
 void Run(string code){
  var b=Encoding.UTF8.GetBytes(code);
  inLua=true;
  try{
   if(luaL_loadbufferx(L,b,(P)b.Length,"PalDaily","t")!=0 || lua_pcallk(L,0,0,0,P.Zero,P.Zero)!=0)throw new Exception(Str(L,-1));
  }finally{inLua=false;}
 }
 int px(int n){return (int)Math.Round(n*scale);}
 System.Drawing.Font Face(int size,bool bold){return new Font("Microsoft YaHei UI",Math.Max(9,px(size)),bold?FontStyle.Bold:FontStyle.Regular,GraphicsUnit.Pixel);}
 Control Make(string kind,string id,int x,int y,int w,int h,string txt,string hint=""){
  Control c;
  if(kind=="check")c=new CheckBox{AutoSize=false,CheckAlign=ContentAlignment.MiddleLeft};
  else if(kind=="edit")c=new TextBox{AutoSize=false,TextAlign=HorizontalAlignment.Center,BorderStyle=BorderStyle.FixedSingle,MaxLength=14};
  else if(kind=="button"||kind=="apply"||kind=="master"||kind=="off"){
   var b=new Button{FlatStyle=FlatStyle.Flat,UseVisualStyleBackColor=false,Cursor=Cursors.Hand,BackColor=kind=="master"?teal:kind=="off"?Color.FromArgb(252,235,228):Color.White};
   b.FlatAppearance.BorderSize=kind=="button"?1:0;b.FlatAppearance.BorderColor=Color.FromArgb(214,225,230);
   b.Click+=delegate{ClickAction(id);};c=b;
  }else c=new Label{TextAlign=ContentAlignment.MiddleLeft,UseMnemonic=false,AutoEllipsis=true};
  c.Name=id;c.Text=txt;c.AccessibleName=txt.Length>0?txt:hint;
  c.Font=Face(kind=="heading"?22:kind=="section"?16:kind=="master"||kind=="off"?15:kind=="key"?13:14,kind=="heading"||kind=="section"||kind=="master"||kind=="off");
  c.ForeColor=kind=="master"?Color.White:kind=="off"||kind=="warn"||kind=="apply"?rust:kind=="section"?teal:kind=="note"||kind=="key"?faint:ink;
  c.SetBounds(px(x),px(y),px(w),px(h)); if(hint!="")tip.SetToolTip(c,hint);
  controls.Add(id,c);Controls.Add(c);return c;
 }
 void ClearUi(){
  tip.RemoveAll();controls.Clear();var old=Controls.Cast<Control>().ToArray();Controls.Clear();foreach(Control c in old)c.Dispose();
 }
 void SizeUi(int w,int h){
  var screen=Screen.FromControl(this).WorkingArea;
  using(var g=CreateGraphics())scale=Math.Min(Math.Max(1,g.DpiX/96.0),Math.Min((screen.Width-48.0)/w,(screen.Height-78.0)/h));
  ClientSize=new Size(px(w),px(h));Location=new Point(screen.Left+(screen.Width-Width)/2,screen.Top+(screen.Height-Height)/2);
 }
 void Landing(string msg){
  SuspendLayout();ClearUi();SizeUi(540,350);
  Make("section","v",32,18,476,30,"PALWORLD     /     STEAM   1.1.0.106683      ·      v05.2");
  Make("heading","logo",30,53,490,42,"幻兽帕鲁   双人助手 · 测试版");
  Make("note","guide",32,106,486,54,"从开始游戏进入自己的世界（单人或房主），下坐骑。\n只在点击连接时检查游戏。连接后所有修改默认关闭。");
  var b=Make("master","connect",32,180,476,51,"连接游戏");
  notice=(Label)Make("note","state",32,238,476,63,msg);
  Make("key","notes",32,304,495,25,"Ctrl + F10  常用开关         Ctrl + F12  全部关闭");
  ResumeLayout();b.Focus();
 }
 void Connect(){
  if(connected||inLua)return;
  try{
   L=NewRuntime();Directory.CreateDirectory(dir);callback=Dispatch;
   lua_pushcclosure(L,callback,0);lua_setglobal(L,"native");disconnect=false;
   SuspendLayout();ClearUi();SizeUi(1216,866);
   using(var r=new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream("daily")))Run(r.ReadToEnd());
   connected=true;ResumeLayout();timer.Start();
  }catch(Exception e){ResumeLayout();Detach("未连接    "+e.Message);}
 }
 void Detach(string msg){
  timer.Stop();KeysForGame(false);restoreWarning=null;
  if(L!=P.Zero){
   try{if(connected)Run("desktopClose()");}catch{restoreWarning="无法核实还原结果，请双方重进世界。";}
   lua_close(L);L=P.Zero;
  }
  if(handle!=P.Zero)CloseHandle(handle);
  handle=P.Zero;pid=0;addr=P.Zero;connected=false;disconnect=false;
  if(restoreWarning!=null){
   if(closing)MessageBox.Show(restoreWarning,"还原提醒");
   else msg=restoreWarning+" "+msg;
  }
  if(!closing)Landing(msg);
 }
 void ClickAction(string id){
  if(inLua||closing)return;
  if(id=="connect"){Connect();return;}
  if(!connected)return;
  try{
   Run("desktopClick('"+id+"')");
   if(id=="disconnect")Detach("已断开。要重新使用，请再次点击连接。");
  }catch(Exception e){Detach("已停止    "+e.Message);}
 }
 void Poll(){
  if(!connected||inLua||closing)return;
  try{
   KeysForGame(Front());Run("desktopTimer()");
   if(disconnect)Detach("游戏或角色已变化，已停止。请重新连接。");
  }catch(Exception e){Detach("连接已停止    "+e.Message);}
 }
 Daily(){
  Text="幻兽帕鲁  ·  双人助手 · 测试版 v05.2";BackColor=bg;FormBorderStyle=FormBorderStyle.FixedSingle;
  AutoScaleMode=AutoScaleMode.None;MaximizeBox=false;StartPosition=FormStartPosition.Manual;DoubleBuffered=true;
  Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
  timer.Tick+=delegate{Poll();};
  FormClosing+=delegate{closing=true;Detach("");};
  Landing("未连接    等待手动操作");
#if QA
  Shown+=delegate{BeginInvoke((Action)Test);};
#endif
 }
 [STAThread]static void Main(){
  var args=Environment.GetCommandLineArgs();
  if(args.Length==2 && args[1]=="--check-runtime"){Environment.ExitCode=CheckRuntime();return;}
  SetProcessDPIAware();Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);
  bool first;using(var guard=new Mutex(true,@"Local\PalDaily03_Solo",out first)){
   if(!first){MessageBox.Show("助手已打开，请从任务栏切回。","幻兽帕鲁");return;}
   Application.Run(new Daily());GC.KeepAlive(guard);
  }
 }
 // KEY_INSERT
 // QA_INSERT
}
