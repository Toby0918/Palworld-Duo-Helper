[DllImport("user32.dll")] static extern bool RegisterHotKey(P h,int id,uint mods,uint vk);
 [DllImport("user32.dll")] static extern bool UnregisterHotKey(P h,int id);
 bool hk10,hk12,hot;
 bool Front(){int id;GetWindowThreadProcessId(GetForegroundWindow(),out id);return pid>0 && id==pid;}
 void KeysForGame(bool on){
  if(on==hot)return;
  hot=on;
  if(on){
   hk10=RegisterHotKey(Handle,903,0x4002,121);
   hk12=RegisterHotKey(Handle,904,0x4002,123);
  }else{
   if(hk10)UnregisterHotKey(Handle,903);
   if(hk12)UnregisterHotKey(Handle,904);
   hk10=hk12=false;
  }
 }
 protected override void WndProc(ref Message m){
  if(m.Msg==0x312 && connected && !inLua && !closing && Front()){
   if(hk10 && m.WParam.ToInt32()==903){ClickAction("master");return;}
   if(hk12 && m.WParam.ToInt32()==904){ClickAction("off");return;}
  }
  base.WndProc(ref m);
 }
