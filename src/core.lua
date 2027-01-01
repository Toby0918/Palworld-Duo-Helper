-- Palworld Steam 1.1.0.106683, build 27199634. CE 7.7 x64.
-- Standalone or locally hosted private worlds. Optional second character on host only.
local EXE='Palworld-Win64-Shipping.exe'
local function check(x,msg) if not x then error(msg or '数据尚未就绪',0) end return x end
local Q,I,F,H=readQword,readInteger,readFloat,readSmallInteger
local function B(a) return readBytes(a,1,false) end
local R={b=B,h=H,i=I,q=Q,f=F}
local W={b=writeBytes,h=writeSmallInteger,i=writeInteger,q=writeQword,f=writeFloat}
local function valid(p) return p and p>0x10000 and p<0x7fffffffffff and p%8==0 end
local function ptr(a) local p=Q(a) check(valid(p),'对象不存在或已卸载') return p end
local pid=check(getProcessIDFromProcessName(EXE),'请先启动 Steam 版幻兽帕鲁')
check(pid~=0,'请先启动游戏')
if getOpenedProcessID()~=pid then openProcess(pid) end
check(getOpenedProcessID()==pid,'无法连接到游戏')
local base=check(getAddressSafe(EXE),'请稍等 CE 载入进程后重试')
local pe=base+check(I(base+60))
check(I(pe+8)==0x6b1669f9 and I(pe+80)==0x9c96000,'仅适配 Steam 1.1.0.106683（27199634）')
local function nm(n)
 if not n or n<0 or n>0x1fffffff then return '' end
 local block=Q(base+0x90f4650+8*(n>>16))
 if not valid(block) then return '' end
 local p=block+2*(n&65535)
 local hdr=H(p) or 0
 local len=hdr>>6
 if len<1 or len>150 or hdr%2~=0 then return '' end
 local bytes=readBytes(p+2,len,true)
 if not bytes or #bytes~=len then return '' end
 return string.char(table.unpack(bytes))
end
local function obj(p)
 if not valid(p) then return false end
 local vt=Q(p)
 return vt and vt>=base+0x680b000 and vt<base+0x8a72000
end
local function name(p) return obj(p) and nm(I(p+24)) or '' end
local function cls(p) return obj(p) and name(Q(p+16)) or '' end
local function isa(a,s)
 local c=obj(a) and Q(a+16)
 for i=1,16 do
  if not obj(c) then return false end
  if name(c)==s then return true end
  c=Q(c+0x40)
 end
 return false
end
local function expect(p,c)
 check(cls(p)==c,'未找到 '..c..' ['..cls(p)..']，请进入本机世界后重试')
 return p
end
local function sub(w,s)
 local t=ptr(w+0x7e0)
 local n=I(w+0x7e8)
 check(n and n>0 and n<512)
 local want='BP_Pal'..s..'_C'
 for i=0,n-1 do
  local p=Q(t+i*24+8)
  if cls(p)==want and Q(p+32)==w then return p end
 end
 error('未找到世界组件 '..s,0)
end
local worldAddr=base+0x9302b10
local w=expect(Q(worldAddr),'World')
local driver=Q(w+0x38)
local host=driver~=0
local flag=host and 1 or 0
local mode=Q(w+0x150)
check(cls(mode)=='BP_PalGamemode_C','请进入自己的世界。访客和专服不支持')
local function owner()
 return getOpenedProcessID()==pid and Q(worldAddr)==w and Q(w+0x150)==mode and Q(w+0x38)==driver
 and (not host or (Q(driver+0x98)==0 and Q(driver+0x150)==w))
end
check((not host or cls(driver)=='NetDriverEOS') and owner(),'只支持自己的本地存档，不能加入他人房间或专服使用')
local gi=expect(Q(w+0x1b8),'BP_PalGameInstance_C')
local gs=expect(Q(w+0x158),'BP_PalGameStateInGame_C')
local guid=readString(ptr(gs+0x398),66,true)
check(guid and #guid==32 and guid:match('^%x+$') and I(gs+0x3a0)==33,'世界标识异常，等待本机世界加载')
local worldName=readString(ptr(gs+0x388),math.min(128,I(gs+0x390)*2),true) or guid:sub(1,8)
local ws=expect(Q(ptr(w+0x30)+0x298),'BP_PalWorldSettings_C')
local pc=expect(Q(ptr(ptr(gi+0x38))+0x30),'BP_PalPlayerController_C')
local ps=expect(Q(pc+0x298),'BP_PalPlayerState_C')
local pl=Q(pc+0x338)
check(isa(pl,'PalPlayerCharacter'),'请下坐骑，等待人物能活动再开启')
local mv=expect(Q(pl+0x320),'PalCharacterMovementComponent')
local par=expect(Q(pl+0x638),'PalCharacterParameterComponent')
local ind=expect(Q(par+0x178),'PalIndividualCharacterParameter')
local sv=ind+0x3e0
local inv=expect(Q(ps+0x638),'BP_PalPlayerInventoryData_C')
local tech=expect(Q(ps+0x648),'PalTechnologyData')
local cfg=expect(Q(gi+0x498),'BP_PalGameSetting_C')
local opt=sub(w,'OptionSubsystem')+0x378
local rep=expect(Q(gs+0x2f8),'PalOptionReplicator')+0x28
local md=expect(Q(gi+0x4c8),'BP_PalMasterDataTables_C')
local db=expect(Q(gi+0x5a0),'BP_PalDatabaseCharacterParameter_C')
local lp=ptr(ptr(gi+0x38))
local function localPlayer()
 if Q(gs+0x298)~=mode or Q(pc+0x330)~=lp or Q(lp+0x30)~=pc or Q(pc+0x518)~=0 then return false end
 if B(gs+0x150)~=3 or B(pc+0x150)~=3 or B(ps+0x150)~=3 or B(pl+0x150)~=3 then return false end
 local list,n=Q(gs+0x2a8),I(gs+0x2b0)
 if not valid(list) or not n or n<1 or n>(host and 32 or 1) then return false end
 for j=0,n-1 do if Q(list+8*j)==ps then return true end end
 return false
end
local function live()
 return owner() and Q(w+0x158)==gs and Q(w+0x1b8)==gi and I(gi+0x40)==1 and valid(Q(gi+0x38)) and Q(Q(gi+0x38))==lp and localPlayer()
 and Q(gs+0x2f8)==rep-0x28 and B(rep+0xb8)==flag and B(opt+0xb8)==flag and Q(opt-0x378+32)==w
 and Q(pc+0x298)==ps and Q(pl+0x2b0)==ps and Q(pl+0x320)==mv
 and Q(pl+0x638)==par and Q(par+0x178)==ind and Q(ind+0x328)==pl and B(sv+0xb0)==1
 and Q(ps+0x638)==inv and Q(ps+0x648)==tech and Q(gi+0x498)==cfg and Q(gi+0x4c8)==md
 and Q(gi+0x5a0)==db and valid(Q(w+0x30)) and Q(Q(w+0x30)+0x298)==ws and B(sv+0x20)>=1 and B(sv+0x20)<=150
end
check(live(),'请从开始游戏进入自己的世界，等待房主角色载入')
local function numeric(v,lo,hi) return v and v>=lo and v<=hi end
check(numeric(F(sv+0x84),0,1000000) and numeric(F(inv+0x188),0,1e9) and numeric(Q(sv+0x78),0,1e13),'角色数据异常')
local function same(k,a,b)
 return a==b or (k=='f' and a and b and math.abs(a-b)<1e-5*math.max(1,math.abs(b)))
end
local session={active={},buttons={},edits={},keys={},busy=false}
local function write(k,a,v)
 if session.guard then check(session.guard(),"同伴已变化") end
 check(getOpenedProcessID()==pid,'连接已失效')
 check(W[k](a,v),'游戏写入失败')
end
-- Changed values are restored conditionally. Never retain pointers to freed rows.
local S=session
S.pending={} S.marks={} S.guid=guid S.world=worldName
local function patch(e,k,a,v,guard,force)
 local old=R[k](a)
 check(old~=nil and old==old,'字段不可读')
 if same(k,old,v) and not force then return end
 e.undo[#e.undo+1]={k,a,old,v,guard}
 if not same(k,old,v) then write(k,a,v) end
end
local function undo(e)
 local lost=0
 for i=#e.undo,1,-1 do
  local u=e.undo[i]
  local ok,res=pcall(function()
   local k,a,x,y,g=table.unpack(u)
   if g and not g() then return false end
   local now=R[k](a)
   if same(k,now,y) then write(k,a,x) elseif not same(k,now,x) then return false end
   return true
  end)
  if not ok or not res then lost=lost+1 end
 end
 return lost
end
local function option(e,o,v)
 check(numeric(F(opt+o),0,1000000),'世界配置读数异常')
 patch(e,'f',opt+o,v)
end
local function rows(e,tablep,expected,fn)
 check(name(tablep)==expected and (cls(tablep)=='CompositeDataTable' or cls(tablep)=='DataTable'),'不匹配的数据表 '..expected)
 local n=I(tablep+0x38)
 local t=ptr(tablep+0x30)
 check(n and n>0 and n<6000 and I(tablep+0x64)==0,'数据表有空行或模组冲突')
 local list={}
 for i=0,n-1 do
  local slot=t+i*24
  local row=ptr(slot+8)
  local key=Q(slot)
  list[#list+1]={row,slot,key}
 end
 for i,r in ipairs(list) do
  local row,slot,key=table.unpack(r)
  local function guard() return Q(tablep+0x30)==t and Q(slot+8)==row and Q(slot)==key end
  fn(row,guard,i,key)
 end
end
local function recipes(e,build,fast,cost)
 local wood
 if not fast then
  local a=ptr(gi+0x528)+0xe0
  check((cost==0 or cost==1) and nm(I(a))=='Wood','材料选项请输入 0 或 1')
  wood=Q(a)
 end
 local function change(r,g)
  if fast then
   local a=r+(build and 0x24 or 0x14)
   if F(a)>1 and F(a)<1e10 then patch(e,'f',a,1,g) end
  else
   local first=true
   for i=0,(build and 3 or 4) do
    local a=r+(build and 0x34 or 0x24)+12*i
    if I(a)~=0 and numeric(I(a+8),1,10000000) then
     patch(e,'i',a+8,first and cost or 0,g)
     if cost==1 then patch(e,'q',a,first and wood or 0,g) end
     first=false
    end
   end
  end
 end
 if not build then
  rows(e,ptr(md+0x38),'DT_ItemRecipeDataTable',change)
 else
  rows(e,ptr(md+0x78),'DT_BuildObjectDataTable',change)
  e.craftCount=#e.undo
  local mgr=sub(w,'MapObjectManager')
  local bo=expect(Q(mgr+0x2b0),'PalBuildOperator')
  local dm=expect(Q(bo+0xa8),'PalBuildObjectDataMap')
  local map=dm+0x28
  local t=ptr(map)
  local n=I(map+8)
  check(n and n>0 and n<=3000 and I(map+0x34)==0 and n==I(ptr(md+0x78)+0x38),'建造配方数量异常')
  local checkRow=false
  for i=0,n-1 do
   local p=t+i*168
   check(Q(p)==Q(p+16),'建造配方结构不匹配')
   if nm(I(p))=='Workbench' then checkRow=true end
  end
  check(checkRow,'未找到原始作业台')
  for i=0,n-1 do
   local p=t+i*168
   local key=Q(p)
   change(p+8,function() return Q(map)==t and Q(p)==key and Q(p+16)==key end)
  end
 end
end
local function container(map,key,c)
 local t=ptr(map)
 local n=I(map+8)
 local x,y=Q(key),Q(key+8)
 check(x and y and (x~=0 or y~=0) and n and n>0 and n<300000)
 
 local function match(a) return Q(a)==x and Q(a+8)==y end
 for j=0,n-1 do
  local b=t+j*32
  if match(b) then
   local z=expect(Q(b+16),c)
   if match(z+0x38) then return z end
  end
 end
 error('找不到角色的容器',0)
end
local function setFor(pc,ps,pl,par,ind,sv,mv,inv,tech,guest)
local option=guest and function() end or option
local function bagSlot(idx,money)
 local bag=container(sub(w,'ItemContainerManager')+0x98,inv+0x100,'PalItemContainer')
 local t=ptr(bag+0x70)
 local n=I(bag+0x78)
 check(n>=1 and n<=500)
 for j=1,n do
  local a=Q(t+(j-1)*8)
  if cls(a)=='PalItemSlot' and ((money and nm(I(a+0x12c))=='Money') or (not money and idx==j)) then
   check(I(a+0x118)==j-1 and I(a+0x154)>0 and I(a+0x12c)~=0,'请先放入可堆叠物品')
   check(Q(a+0x190)==0 and Q(a+0x134)==0 and Q(a+0x13c)==0 and Q(a+0x144)==0 and Q(a+0x14c)==0,'不改动态物品或装备')
   local asset=ptr(ptr(gi+0x528)+0x28)
   local map=ptr(asset+0x30)
   local count=I(asset+0x38)
   check(count>0 and count<10000)
   local id=Q(a+0x12c)
   for k=0,count-1 do
    if Q(map+24*k)==id then
     local data=ptr(map+24*k+8)
     check(isa(data,'PalStaticItemDataBase'))
     local cap=I(data+0x78)
     check(cap and cap>1 and cap<0x80000000,'该物品不可堆叠')
     return a+0x154,cap,nm(I(a+0x12c))
    end
   end
   error('缺少堆叠参数',0)
  end
 end
 error(money and '需要背包中已有金币' or '背包格号超出范围',0)
end
local function party()
 if not guest and S.batch then return S.batch end
 local ot=expect(Q(ps+0x628),'PalPlayerOtomoData')
 local team=container(sub(w,'CharacterContainerManager')+0x90,ot+0x28,'PalIndividualCharacterContainer')
 local list=ptr(team+0x80)
 local count=I(team+0x88)
 check(count>=1 and count<=20)
 local members={}
 for j=0,count-1 do
  local slot=Q(list+8*j)
  if cls(slot)=='PalIndividualCharacterSlot' then
   local handle=Q(slot+0x60)
   if cls(handle)=='PalIndividualCharacterHandle' then
    local key=handle+0x58
    local x,y=Q(key),Q(key+8)
    if x and y and (x~=0 or y~=0) then members[x..'/'..y]=true end
   end
  end
 end
 local cm=sub(w,'CharacterManager')
 local map=ptr(cm+0x100)
 local size=I(cm+0x108)
 check(size and size>0 and size<=30000)
 local found={}
 for i=0,size-1 do
  local a=Q(map+i*64+48)
  if valid(a) then
   local x,y=Q(a+0x340),Q(a+0x348)
   if x and y and members[x..'/'..y] and cls(a)=='PalIndividualCharacterParameter' and B(a+0x490)==0 then
    found[#found+1]={a,x,y}
   end
  end
 end
 check(#found>0,'未找到已载入的随身帕鲁，先召唤再按')
 return found
end
local function weapon()
 local sh=expect(Q(pl+0xc60),'PalShooterComponent')
 local a=Q(sh+0x5e0)
 check(isa(a,'PalWeaponBase') and I(a+12)>0,'请先拿出已装备的武器')
 local id=I(a+12)
 return a,function() return obj(a) and I(a+12)==id and isa(a,'PalWeaponBase') end
end
-- key, label, default, min, max, action, optional note
local items={}
local function def(key,label,v,lo,hi,fn,note,once)
 items[#items+1]={key=key,label=label,v=v,lo=lo,hi=hi,fn=fn,note=note,once=once}
end
local function simple(key,label,fn,note) def(key,label,nil,nil,nil,fn,note) end
local function direct(k,a,lo,hi)
 return function(e,v)
  check(numeric(R[k](a),lo,hi),'原值不在合理范围')
  patch(e,k,a,v)
 end
end
local function optRate(o) return function(e,v) option(e,o,v) end end
local function once(key,label,v,lo,hi,k,a)
 def(key,label,v,lo,hi,function(e,n)
  check(numeric(R[k](a),0,hi),'原点数超出范围')
  write(k,a,n)
  check(R[k](a)==n)
 end,'一次写入，可能存档；重新打开对应页面查看',true)
end
local function keep(e,fn) e.tick=fn fn() end
simple('1','无敌模式',function(e) patch(e,'b',par+0xcb,1) patch(e,'b',par+0x738,1) end,'不保证免疫剧情死亡或地形伤害')
simple('2','锁定当前生命',function(e)
 local hp=Q(sv+0x78) check(numeric(hp,1,1e12),'角色已倒地')
 patch(e,'b',par+0x739,1)
 keep(e,function() local now=Q(sv+0x78) if now>0 and now<hp then write('q',sv+0x78,hp) end end)
end,'锁定开启时的生命值，保留更高的回血量')
simple('3','无限护盾',function(e)
 check(Q(sv+0x108)>0,'请先穿戴护盾')
 keep(e,function() local m=Q(sv+0x108) if numeric(m,1,1e12) and Q(sv+0x100)<m then write('q',sv+0x100,m) end end)
end)
simple('4','满饱腹度',function(e)
 option(e,0x40,0)
 keep(e,function() local m=F(sv+0x16c) if numeric(m,1,1e5) and F(sv+0x84)<m then write('f',sv+0x84,m) end end)
end)
simple('5','无限体力',function(e)
 patch(e,'b',par+0xc8,1) option(e,0x44,0)
 keep(e,function() local m=Q(sv+0x120) if numeric(m,1,1e12) and Q(par+0x4b0)<m then write('q',par+0x4b0,m) end end)
end)
simple('6','降低敌人索敌',function(e) patch(e,'b',ind+0x3d1,0) end,'影响 AI 选敌，不清除已产生的仇恨')
simple('7','关闭体温判定',function(e)
 local a=expect(Q(pl+0x1240),'PalBodyTemperatureComponent')
 patch(e,'b',a+0x158,0,function() return Q(pl+0x1240)==a end)
end,'已存在的异常状态可能保留')
def('8','捕获倍率',100,1,1000,function(e,v)
 option(e,0x28,v)
 if v>=100 then
  local map=cfg+0x14d0
  local t=ptr(map)
  check(I(map+8)==10 and I(map+0x34)==0 and I(t)==1 and I(t+4)==7 and I(t+144)==10 and I(t+148)==64,'球等级表不匹配，请用 99 以下倍率')
  patch(e,'i',t+4,64,function() return Q(map)==t and I(t)==1 and I(map+8)==10 end)
 end
end,'满 100 倍时普通球等级参数升至 64，受限目标除外，非必抓')
def('9','稀有刷新参数',100,0,100,direct('f',cfg+0xe0,0,100),'只影响后续符合条件的刷新，非必出')
simple('0','常规掉落率 100%',function(e)
 rows(e,ptr(db+0xe8),'DT_PalDropItem',function(r,g)
  for i=0,9 do local a=r+0x1c+20*i
   if I(a-8)~=0 and F(a)>0 and F(a)<100 then patch(e,'f',a,100,g) end
  end
 end)
end,'普通掉落表内非零概率项，不改区域专属池')
def('.','击杀掉落倍率',3,1,100,optRate(0x78))
simple('*','超高伤害',function(e) option(e,0x38,1000) end,'玩家攻击倍率 1000，不保证一击击杀')
def('+','攻击倍率',3,0.1,100,optRate(0x38))
def('-','防御倍率',5,0.1,100,function(e,v) option(e,0x3c,1/v) end,'受到的伤害按倍率倒数计算')
local function itemedit(money)
 return function(e,n)
  local a,cap,id=bagSlot(money and 1 or S.slot,money)
  check(n<=cap,'该物品的堆叠上限为 '..cap)
  check(live() and I(a)>0,'物品已移动')
  write('i',a,n) check(I(a)==n)
  return id..' → '..n..'，重新打开背包查看'
 end
end
def('C1','金币数量',50000,1,999999999,itemedit(true),'仅改背包里已有的金币，一次写入',true)
def('C2','背包格数量',99,1,999999999,itemedit(false),'在底部选择格号，左上第 1 格；修改可堆叠物品',true)
simple('C3','负重系数归零',function(e) option(e,0xc8,0) patch(e,'f',inv+0x184,0) end,'移动一件物品可触发重算')
simple('C4','装备不耗耐久',function(e) option(e,0x19c,0) patch(e,'f',cfg+0x380,0) end,'减少新消耗，不修复已有损耗')
simple('C5','食物保鲜',function(e) option(e,0x1a8,0)
 local bag=container(sub(w,'ItemContainerManager')+0x98,inv+0x100,'PalItemContainer')
 local x,y=Q(bag+0x38),Q(bag+0x40)
 check(numeric(F(bag+0xb0),0,10000))
 patch(e,'f',bag+0xb0,0,function() return cls(bag)=='PalItemContainer' and Q(bag+0x38)==x and Q(bag+0x40)==y end)
end,'冻结当前背包腐败进度，不能还原变质食物')
def('C6','制作免材料',0,0,1,function(e,v) recipes(e,false,false,v) end,'0 免材料，1 用一份木材。先关菜单，普通作业台限量保护仍需核对数量')
def('C7','建造免材料',0,0,1,function(e,v) recipes(e,true,false,v) end,'先关菜单。0 免材料，1 用一份木材。0/0 仍可放置，需解锁科技')
simple('C8','快速制作和建造',function(e) recipes(e,false,true) e.craftCount=#e.undo recipes(e,true,true) end,'切换后新建的任务生效，保留原有零耗时配方')
simple('C9','暂停昼夜流逝',function(e) option(e,0x1c,0) option(e,0x20,0) end,'若当前世界已缓存昼夜时长，可能不生效')
def('C0','昼夜流速',0.5,0.05,10,function(e,v) option(e,0x1c,v) option(e,0x20,v) end,'同步调整白天与夜晚，部分场景会缓存')
def('C.','游戏速度',2.5,0.1,5,direct('f',ws+0x3c8,0.01,20),'世界时间缩放，不影响系统时钟')
local function palmode(mode)
 return function(e)
  local pals=party()
  local tasks={}
  for _,p in ipairs(pals) do
   local a,x,y=table.unpack(p)
   local save=a+0x3e0
   local function guard() return Q(a+0x340)==x and Q(a+0x348)==y and B(save+0xb0)==0 and cls(a)=='PalIndividualCharacterParameter' end
   if mode==1 and Q(save+0x78)>0 then
    local hp=Q(save+0x78)
    tasks[#tasks+1]=function() if guard() and Q(save+0x78)>0 and Q(save+0x78)<hp then write('q',save+0x78,hp) end end
   elseif mode==2 or mode==3 then
    local o=mode==2 and 0x84 or 0x12c
    tasks[#tasks+1]=function() if guard() then local m=mode==2 and F(save+0x16c) or 100
     if numeric(m,1,10000) and F(save+o)<m then write('f',save+o,m) end end end
   elseif mode==4 then
    local actor=Q(a+0x328)
    if obj(actor) then
     local c=Q(actor+0x638)
     if cls(c)=='PalCharacterParameterComponent' and Q(c+0x178)==a then
      local function still() return guard() and Q(a+0x328)==actor and Q(actor+0x638)==c and Q(c+0x178)==a end
      patch(e,'b',c+0xc8,1,still,true)
      tasks[#tasks+1]=function()
       if still() then
        local m=Q(save+0x120)
        if numeric(m,1,1e10) and numeric(Q(c+0x4b0),0,m-1) then write('q',c+0x4b0,m) end
       end
      end
     end
    end
   end
  end
  check(#tasks+#e.undo>0,'请先召唤随身帕鲁')
  if #tasks>0 then keep(e,function() for _,fn in ipairs(tasks) do fn() end end) end
 end
end
for i,label in ipairs({'帕鲁锁定生命','帕鲁满饱腹度','帕鲁满 SAN','出战帕鲁无限体力'}) do
 def('A'..i,label,nil,nil,nil,palmode(i),'对已加载的随身帕鲁生效，可勾选自动跟随')
end
def('A5','帕鲁技能冷却加速',100,1,1000,function(e,v)
 local pals=party()
 -- Change only learned skills belonging to current party members.
 local count=0
 for _,p in ipairs(pals) do
  local a,x,y=table.unpack(p)
  local act=Q(a+0x328)
  local con=obj(act) and Q(act+0x2c8)
  local ss=obj(con) and Q(con+0x400)
  if cls(ss)=='PalActiveSkillSlot' and Q(ss+0x28)==act then
   local t=Q(ss+0x30)
   if valid(t) and numeric(I(ss+0x38),1,12) and I(ss+0x5c)==128 and I(ss+0x58)==I(ss+0x38) then
    for j=0,I(ss+0x38)-1 do
     local slot=t+j*24
     local sk=Q(slot+8)
     if (I(ss+0x40)&(1<<j))~=0 and I(slot)<12 and cls(sk)=='PalActiveSkill' and numeric(F(sk+0x68),0.01,36000) then
      local id=I(sk+12)
      local function validSkill()
       return Q(a+0x340)==x and Q(a+0x348)==y and Q(a+0x328)==act and Q(act+0x2c8)==con and Q(con+0x400)==ss and Q(ss+0x30)==t and (I(ss+0x40)&(1<<j))~=0 and Q(slot+8)==sk and I(sk+12)==id and cls(sk)=='PalActiveSkill'
      end
      patch(e,'f',sk+0x68,math.max(0.01,F(sk+0x68)/v),validSkill)
      count=count+1
     end
    end
   end
  end
 end
 check(count>0,'请先召唤已学习主动技能的帕鲁')
 return '已处理 '..count..' 个主动技能'
end,'主动技能冷却倍率，动作和 AI 等待仍需时间')
simple('A6','当前武器无限弹匣',function(e) local a,g=weapon()
 local d=expect(Q(a+0x688),'PalDynamicWeaponItemDataBase')
 check(numeric(I(d+0xac),1,10000) and B(a+0x3a3)==1,'请拿出有弹匣的枪')
 if guest then
  patch(e,'b',a+0x4f8,1,g)
  return
 end
 local id=Q(a+0x738)
 if not id or id==0 then id=Q(a+0x400) end
 check(id and id~=0,'请先装弹')
 local bag=container(sub(w,'ItemContainerManager')+0x98,inv+0x100,'PalItemContainer')
 local t=ptr(bag+0x70)
 local ammo={}
 check(numeric(I(bag+0x78),1,500))
 for j=0,I(bag+0x78)-1 do
  local slot=Q(t+8*j)
  if cls(slot)=='PalItemSlot' and Q(slot+0x12c)==id and Q(slot+0x190)==0 and I(slot+0x154)>=2 then
   ammo[#ammo+1]={slot,j,I(slot+0x154)}
  end
 end
 check(#ammo>0,'需要同型号备用弹至少 2 发')
 patch(e,'b',a+0x4f8,1,g)
 keep(e,function()
  check(g() and Q(a+0x688)==d and Q(bag+0x70)==t and (Q(a+0x738)==id or (Q(a+0x738)==0 and Q(a+0x400)==id)))
  local shooting=Q(ptr(pl+0xc60)+0x5e0)==a and B(pc+0x544)%2==0
  for _,row in ipairs(ammo) do
   local slot,j,prev=table.unpack(row)
   check(Q(t+j*8)==slot and Q(slot+0x12c)==id and Q(slot+0x190)==0 and I(slot+0x118)==j)
   local n=I(slot+0x154)
   check(n and n>0)
   if shooting and n==prev-1 then write('i',slot+0x154,prev) else row[3]=n end
  end
 end)
end,'需至少 2 发同型号备用弹。开启跟随后可换枪，整理背包前关闭')
simple('A7','缩短爪钩等武器冷却',function(e)
 local a,g=weapon() check(F(a+0x4e4)>0,'该武器没有对应冷却计时')
 patch(e,'f',a+0x4e4,0.01,g)
end,'仅修改带有冷却计时的武器')
simple('A8','超高经验',function(e) option(e,0x24,100) end,'经验收益 100 倍，升级会存档')
def('A9','经验倍率',5,0.1,100,optRate(0x24),'获得的经验会存档')
once('A0','可用属性点',10,0,999,'h',sv+0x174)
once('A.','科技点',100,0,99999,'i',tech+0x150)
once('A+','古代科技点',50,0,99999,'i',tech+0x154)
def('A-','玩家动作速度',1.5,0.1,4,direct('f',pl+0x64,0.01,20))
def('A/','附近 AI 速度',0.5,0.05,3,function(e,v)
 local cm=sub(w,'CharacterManager')
 local t=ptr(cm+0x100)
 local count=I(cm+0x108)
 check(count>0 and count<=30000)
 for i=0,count-1 do
  local a=Q(t+i*64+48)
  if cls(a)=='PalIndividualCharacterParameter' and B(a+0x490)==0 then
   local actor=Q(a+0x328)
   if isa(actor,'PalCharacter') and not isa(actor,'PalPlayerCharacter') and numeric(F(actor+0x64),0.01,20) then
    local uid=I(actor+12)
    patch(e,'f',actor+0x64,v,function() return obj(actor) and I(actor+12)==uid and Q(a+0x328)==actor end)
   end
  end
 end
 check(#e.undo>0,'附近没有适用目标')
end,'影响当前已加载的非玩家角色，可能包括友方')
def('A*','地面移动倍率',1.8,0.25,5,function(e,v)
 for _,o in ipairs({0x1f8,0x1180,0x2338,0x233c,0x2340}) do local a=mv+o local f=F(a)
 if numeric(f,1,10000) then patch(e,'f',a,f*v) end end
end,'仅地面步行和冲刺，部分动作会重算速度')
def('AI','起跳速度',1100,100,3000,direct('f',mv+0x17c,0,10000),'初始一般为 700，数值过高有坠落风险')
simple('AD','连续跳跃',function(e) patch(e,'i',pl+0x424,9999) end,'将角色连续跳跃次数上限提高到 9999')
def('S1','等级基础生命',1500,1,99999,function(e,v)
 rows(e,ptr(db+0xd0),'DT_PalPlayerParameter',function(r,g) patch(e,'i',r+0xc,v,g) end)
end,'基础生命值，不含加点；最终上限可能需角色重算')
def('S2','最大护盾',1000,1,99999,function(e,v)
 check(Q(sv+0x108)>0,'请先穿戴护盾') patch(e,'q',sv+0x108,v*1000)
end,'卸下护盾前请关闭')
def('S3','最大饱腹度',200,1,10000,direct('f',sv+0x16c,0,1e6),'角色属性可能写入存档')
def('S4','最大体力',300,1,10000,function(e,v) patch(e,'q',sv+0x120,v*1000) end,'角色属性可能写入存档')
def('S5','工作速度',1000,1,100000,direct('i',sv+0xec,0,1000000),'角色属性可能写入存档')
def('S6','负重上限',3000,1,100000,function(e,v)
 patch(e,'f',inv+0x188,v) patch(e,'f',inv+0x18c,v)
end,'重新打开背包查看，装备变化可能触发重算')
check(#items==48)
local function palKey()
 local pals=party()
 local summary={}
 for _,p in ipairs(pals) do
  local a,x,y=table.unpack(p)
  local act=Q(a+0x328)
  local c=obj(act) and Q(act+0x2c8)
  local skill=obj(c) and Q(c+0x400)
  local key={a,x,y,act or 0,skill or 0}
  if cls(skill)=='PalActiveSkillSlot' and numeric(I(skill+0x38),1,12) and valid(Q(skill+0x30)) then
   for j=0,I(skill+0x38)-1 do key[#key+1]=Q(Q(skill+0x30)+24*j+8) or 0 end
  end
  summary[#summary+1]=table.concat(key,':')
 end
 table.sort(summary)
 return table.concat(summary,'/'),pals
end
local function gunKey()
 local a=weapon()
 return table.concat({a,I(a+12),Q(a+0x688) or 0,Q(a+0x738) or 0},':')
end
return {items=items,bagSlot=bagSlot,party=party,weapon=weapon,palKey=palKey,gunKey=gunKey}
end
local own=setFor(pc,ps,pl,par,ind,sv,mv,inv,tech,false)
local items,bagSlot,party,weapon,palKey,gunKey=own.items,own.bagSlot,own.party,own.weapon,own.palKey,own.gunKey

local conflicts={[12]=13,[13]=12,[23]=24,[24]=23,[33]=34,[34]=33}
-- Snapshot only the current world's main save and player files. ZIP/STORE, no external commands.
local home=check(os.getenv('LOCALAPPDATA'),'无法定位本地目录')..'\\Pal\\'
local backupDir=home..'CE-Solo-Backups\\'
local function ensureBackupDir()
 -- Desktop Connect creates this folder. CT may be the first entry ever used.
 if desktopControl then return end
 local path=backupDir:sub(1,-2)
 local function exists()
  for _,dir in pairs(getDirectoryList(home,false)) do
   if dir:gsub('[/\\]+$',''):lower()==path:lower() then return true end
  end
 end
 local ok,ready=pcall(function()
  if exists() then return true end
  -- Resolve only in CE itself. The parent Pal folder already exists.
  local mkdir=getAddressSafe('kernel32.CreateDirectoryW',true)
  if mkdir and mkdir~=0 then executeCodeLocalEx(mkdir,{type=4,value=path},0) end
  return exists()
 end)
 check(ok and ready,'备份目录不可用，请在 %LOCALAPPDATA%\\Pal 下创建 CE-Solo-Backups 并检查写入权限')
end
local function fileRead(p,limit)
 local f=io.open(p,'rb')
 if not f then return end
 local n=f:seek('end')
 if not n or n>limit then f:close() return end
 f:seek('set',0)
 local d=f:read('*a')
 f:close()
 if d and #d==n then return d end
end
local function store(p,d)
 local fp=check(io.open(p,'wb'),'无法创建本地文件')
 local ok=fp:write(d)
 local done=fp:close()
 check(ok and done and fileRead(p,#d)==d,'文件写入校验失败')
end
local function saveFolder(guid)
 local root=home..'Saved\\SaveGames\\'
 local matches={}
 for _,dir in pairs(getDirectoryList(root,false)) do
  local acct=dir:match('(%d+)[/\\]?$')
  if acct and #acct==17 then
   local p=root..acct..'\\'..guid..'\\'
   if fileExists(p..'Level.sav') then matches[#matches+1]=p end
  end
 end
 check(#matches==1,'无法唯一匹配世界目录')
 return matches[1]
end
local function paths(root)
 local t,has={},{}
 local function list(prefix)
  for _,file in pairs(getFileList(root..prefix,'*.sav',false)) do
   local name=file:match('([^/\\]+)$')
   check(name and name:match('^[%w_%-]+%.sav$'),'不支持的存档名称')
   local k=prefix..name
   t[#t+1]=k
   has[k]=true
  end
 end
 list('') list('Players\\')
 check(has['Level.sav'] and has['LevelMeta.sav'] and has['Players\\00000000000000000000000000000001.sav'] and #t<1000,'存档尚不完整')
 table.sort(t)
 return t
end
local crcT={}
for a=0,255 do
 local c=a
 for i=1,8 do c=(c>>1)~((c&1)*0xedb88320) end
 crcT[a]=c
end
local function crc32(data)
 local c=0xffffffff
 for i=1,#data do
  c=(c>>8)~crcT[(c~data:byte(i))&255]
  if i%65536==0 then coroutine.yield() end
 end
 return c~0xffffffff
end
local function snapshot(guid,slot,alive)
 ensureBackupDir()
 local r=saveFolder(guid)
 local files=paths(r)
 local sourceBytes,total,body,central,raw=0,0,{},{},{}
 local now=os.date('*t')
 local tm=(now.hour<<11)|(now.min<<5)|(now.sec>>1)
 local day=((now.year-1980)<<9)|(now.month<<5)|now.day
 for _,path in ipairs(files) do
  check(alive(),'已离开世界')
  local d=check(fileRead(r..path,67108864-sourceBytes),'存档不可读或总量超过 64 MiB')
  check(#d>0,'等待游戏完成存档')
  sourceBytes=sourceBytes+#d
  raw[path]=d
  local name=path:gsub('\\','/')
  local h=string.pack('<I2I2I2I2I2I4I4I4I2I2',20,0,0,tm,day,crc32(d),#d,#d,#name,0)
  local l='PK\3\4'..h..name
  central[#central+1]='PK\1\2'..string.pack('<I2',20)..h..string.pack('<I2I2I2I4I4',0,0,0,0,total)..name
  body[#body+1]=l body[#body+1]=d total=total+#l+#d
  coroutine.yield()
 end
 check(table.concat(files,'|')==table.concat(paths(r),'|'),'存档列表有变化，稍后重试')
 for _,path in ipairs(files) do
  check(raw[path]==fileRead(r..path,#raw[path]),'游戏正在存档，稍后重试')
 end
 check(alive(),'已离开世界')
 local tail=table.concat(central)
 local mark='PalDaily05-'..guid
 local data=table.concat(body)..tail..'PK\5\6'..string.pack('<I2I2I2I2I4I4I2',0,0,#files,#files,#tail,total,#mark)..mark
 local path=backupDir..mark..'-'..slot..'.zip'
 if fileExists(path) then
  local old=fileRead(path,68000000)
  check(old and old:sub(-#mark)==mark,'已有同名文件，未覆盖')
 end
 local tmp=path..'.'..os.time()..'.part'
 check(not fileExists(tmp),'备份处理中')
 store(tmp,data)
 if fileExists(path) then
  local prev=path..'.prev'
  check(not fileExists(prev) and os.rename(path,prev),'旧备份被占用')
  if not os.rename(tmp,path) then os.rename(prev,path) error('备份无法就位',0) end
  if fileRead(path,#data)==data then os.remove(prev) end
 else check(os.rename(tmp,path),'无法保存备份') end
 check(fileRead(path,#data)==data,'备份校验失败')
 return path
end

local Duo
-- Extend the low 32 bits of either entry's millisecond clock across wraps.
local lastTick,elapsed=nil,0
local function clockMs()
 local current=getTickCount() & 0xffffffff
 if lastTick then elapsed=elapsed+((current-lastTick) & 0xffffffff) end
 lastTick=current
 return elapsed
end
local function title(i)
 local x=items[i]
 return (S.active[i] and (Duo and Duo.fx[i] and '●双 ' or Duo and Duo.wait[i] and '●候 ' or '●  ') or S.pending[i] and '等  ' or (x.once and '写入  ' or ''))..x.label
end
local function status(t,bad)
 S.last=t
 S.status.Font.Color=bad and 0x3030b0 or 0x685527
 S.status.Caption=t
end
-- Two-player, owner-side only. Consent belongs to this particular guest and pawn.
Duo={enabled=false,fx={},wait={},supported={},skipped=0}
for _,i in ipairs({1,2,3,4,5,6,7,17,19,26,27,28,29,30,31,32,38,40,41,42}) do Duo.supported[i]=true end
local function identify(previous)
 if not host then return 'solo' end
 local n,c=I(gs+0x2b0),I(driver+0xa8)
 if n==1 and c==0 then return 'solo' end
 if not previous and (n~=2 or c~=1) then return 'busy' end
 if not numeric(n,2,32) or not numeric(c,1,31) then return 'busy' end
 local list,clients=ptr(gs+0x2a8),ptr(driver+0xa0)
 local guest,conn
 if previous then
  -- Restoration only. Check that both links still belong to the original player.
  for j=0,n-1 do if Q(list+j*8)==previous.ps then guest=previous.ps end end
  for j=0,c-1 do if Q(clients+j*8)==previous.conn then conn=previous.conn end end
  if not guest or not conn then return 'busy' end
 else
  local a,b=Q(list),Q(list+8)
  guest=a==ps and b or b==ps and a
  conn=ptr(clients)
 end
 if not guest or guest==ps or cls(guest)~='BP_PalPlayerState_C' then return 'busy' end
 if not isa(conn,'NetConnection') or Q(conn+0x58)~=driver then return 'busy' end
 local ctl=ptr(conn+0x30)
 if ctl==pc or cls(ctl)~='BP_PalPlayerController_C' or Q(ctl+0x330)~=conn or Q(ctl+0x518)~=conn
  or Q(ctl+0x298)~=guest or Q(guest+0x140)~=ctl then return 'busy' end
 local pawn=ptr(ctl+0x2d0)
 if pawn==pl or not isa(pawn,'PalPlayerCharacter') or Q(guest+0x308)~=pawn or Q(pawn+0x2b0)~=guest or Q(pawn+0x2c8)~=ctl
  or B(pawn+0x150)~=3 or B(ctl+0x150)~=3 or B(guest+0x150)~=3 then return 'busy' end
 local p=expect(Q(pawn+0x638),'PalCharacterParameterComponent')
 local id=expect(Q(p+0x178),'PalIndividualCharacterParameter')
 local bag=expect(Q(guest+0x638),'BP_PalPlayerInventoryData_C')
 local move=expect(Q(pawn+0x320),'PalCharacterMovementComponent')
 if Q(id+0x328)~=pawn or B(id+0x490)~=1 or not numeric(B(id+0x400),1,150)
  or p==par or id==ind or bag==inv or move==mv then return 'busy' end
 local key=table.concat({conn,I(conn+12),ctl,I(ctl+12),guest,I(guest+12),I(guest+0x294),pawn,I(pawn+12),id,I(id+12),p,bag,move},'/')
 return key,{ps=guest,pc=ctl,pl=pawn,par=p,ind=id,inv=bag,mv=move,conn=conn}
end
function Duo.read(previous)
 local ok,k,g=pcall(identify,previous)
 if not ok then return 'busy' end
 return k,g
end
local function allowed()
 if not host then return true end
 local k=Duo.read()
 return (k=='solo' and (not Duo.key or Duo.key=='solo')) or
  (k~='solo' and k~='busy' and k==Duo.key and S.consent.Checked==true and Duo.ready==true)
end
function Duo.valid()
 return Duo.enabled and host and S.consent.Checked and live() and Duo.ready and Duo.key==Duo.read()
end
function Duo.wrap(fn,...)
 -- Gate every guest write, including deferred tick closures and error rollback.
 session.guard=Duo.valid
 local ok,why=pcall(fn,...)
 session.guard=nil
 return ok,why
end
function Duo.release(i)
 local e=Duo.fx[i]
 Duo.fx[i]=nil Duo.wait[i]=nil
 if e then
  local ok,lost=pcall(function()
   if not live() or not Duo.previous or Duo.key~=Duo.read(Duo.previous) then return #e.undo end
   session.guard=function() return live() and Duo.key==Duo.read(Duo.previous) end
   return undo(e)
  end)
  session.guard=nil
  Duo.skipped=Duo.skipped+(ok and lost or #e.undo)
 end
 if S.buttons[i] then S.buttons[i].Caption=title(i) end
end
function Duo.stop()
 Duo.enabled=false
 for i in pairs(Duo.supported) do if Duo.fx[i] or Duo.wait[i] then Duo.release(i) end end
 Duo.partner=nil Duo.previous=nil Duo.nextPin=nil Duo.pals=nil Duo.gun=nil
 if S.sync then S.sync.Caption='开启双人同步' end
end
function Duo.syncOne(i)
 local src=S.active[i]
 if not Duo.enabled or not src or not Duo.supported[i] or Duo.fx[i] then return end
 Duo.wait[i]=nil
 local e={undo={}}
 local ok,why=Duo.wrap(function()
  check(Duo.valid(),'同伴状态变化')
  local fn=Duo.partner.items[i]
  check(not fn.once)
  fn.fn(e,src.value)
 end)
 Duo.fx[i]=e
 if not ok then
  Duo.release(i)
  Duo.wait[i]=tostring(why)
 end
 S.buttons[i].Caption=title(i)
end
function Duo.maintain(now)
 if not Duo.enabled then return end
 if not Duo.valid() then Duo.stop() return end
 if not Duo.nextPin or now>=Duo.nextPin then
  Duo.nextPin=now+700
  local api=Duo.partner
  local function target(first,last,fn,prev)
   local need=false
   for j=first,last do if S.active[j] then need=true end end
   if not need then return nil end
   local ok,key=pcall(fn)
   if not ok then key='' end
   if prev and prev~=key then
    for j=first,last do if Duo.fx[j] then Duo.release(j) if not S.follow.Checked then Duo.wait[j]='目标已更换，请重开此项' end end end
   end
   return key
  end
  if Duo.fx[3] and Q(Duo.previous.ind+0x4e8)<=0 then Duo.release(3) Duo.wait[3]='同伴未穿戴护盾' end
  Duo.pals=target(26,30,api.palKey,Duo.pals)
  Duo.gun=target(31,32,api.gunKey,Duo.gun)
  for i in pairs(Duo.supported) do
   if S.active[i] then
    if not Duo.wait[i] or S.follow.Checked then Duo.syncOne(i) end
   elseif Duo.fx[i] or Duo.wait[i] then Duo.release(i) end
  end
 end
 for i,e in pairs(Duo.fx) do
  if e.tick then
   local ok,why=Duo.wrap(e.tick)
   if not ok then Duo.release(i) Duo.wait[i]=tostring(why) S.buttons[i].Caption=title(i) end
  end
 end
end
function Duo.paint()
 if not S.sync then return end
 local msg
 if not Duo.ready then
  msg=Duo.key=='solo' and '等待一位朋友加入私人世界' or '等待稳定的双人房间，请双方下坐骑'
 elseif not S.consent.Checked then msg='双方同意后勾选上方，再点左侧按钮'
 elseif not Duo.enabled then msg='当前只开房主功能，世界规则仍可能影响双方'
 else
  local n,m,first=0,0
  for i in pairs(Duo.fx) do n=n+1 end
  for i in pairs(Duo.wait) do m=m+1 first=first or i end
  msg='双人 '..n..' 项   等待 '..m..' 项'..(first and '  ·  '..items[first].label..' '..Duo.wait[first] or '  ·  双表示房主端已执行')
 end
 if Duo.skipped>0 then msg='跳过 '..Duo.skipped..' 处恢复，请重进世界  /  '..msg end
 if msg~=Duo.message then S.shared.Caption=msg Duo.message=msg end
 local on=Duo.ready==true and S.consent.Checked==true
 if S.sync.Enabled~=on then S.sync.Enabled=on end
end

local function off(i)
 local e=S.active[i]
 if not e then return 0 end
 S.active[i]=nil Duo.release(i)
 local n=undo(e)
 S.hostSkipped=(S.hostSkipped or 0)+n
 if (i==44 or i==45 or i==46) and live() then
  local k=i==45 and 'f' or 'q'
  local curr=i==44 and sv+0x100 or i==45 and sv+0x84 or par+0x4b0
  local max=R[k](sv+(i==44 and 0x108 or i==45 and 0x16c or 0x120))
  if numeric(max,0,1e12) and numeric(R[k](curr),max,1e12) and R[k](curr)>max then write(k,curr,max) end
 end
 S.buttons[i].Caption=title(i)
 if S.edits[i] then S.edits[i].Enabled=true end
 return n
end
local function reset()
 local before=Duo.skipped Duo.stop()
 local n=Duo.skipped-before
 for i in pairs(S.pending) do S.pending[i]=nil S.buttons[i].Caption=title(i) end
 if live() then
  for i=#items,1,-1 do n=n+off(i) end
 end
 return n
end
local function toggleRaw(i)
 if S.busy or S.stopped then return end
 S.busy=true
 local e={undo={}}
 local ok,err=pcall(function()
  check(live(),'已离开当前角色，请重新打开表')
  check(Q(pc+0x338)==pl or S.active[i],'请先下坐骑再开启')
  local x=items[i]
  if S.active[i] then
   local n=off(i)
   status('已关闭 · '..x.label..(n>0 and '  |  跳过 '..n..' 个已变化的值' or ''),n>0)
   return
  end
  check(allowed(),'有同伴联机。征得同意后勾选右上角，本次连接有效')
  local v
  if x.v then
   v=tonumber(S.edits[i].Text)
   check(numeric(v,x.lo,x.hi) and (not (x.once or i>=43 or i==20 or i==21) or v%1==0),'请输入 '..x.lo..' 至 '..x.hi..((x.once or i>=43) and ' 的整数' or ' 的数值'))
  end
  if i==16 then S.slot=tonumber(S.slotEdit.Text) check(numeric(S.slot,1,500) and S.slot%1==0,'格号从 1 开始') end
  if conflicts[i] then off(conflicts[i]) end
  if i==20 or i==21 or i==22 then check(B(pc+0x544)%2==0,'请先退出菜单') end
  local info=x.fn(e,v)
  if not x.once then
   e.value=v S.active[i]=e Duo.syncOne(i)
   S.buttons[i].Caption=title(i)
   if S.edits[i] then S.edits[i].Enabled=false end
  end
  status((x.once and '已写入' or '已开启')..' · '..x.label..'   '..(info or x.note or ''))
 end)
 if not ok then
  if #e.undo>0 and live() then S.hostSkipped=(S.hostSkipped or 0)+undo(e) end
  S.active[i]=nil Duo.release(i)
  status(items[i].label..'  |  '..tostring(err),true)
 end
 S.busy=false
 return ok,err
end
local keycode={['.']=110,['*']=106,['+']=107,['-']=109,['/']=111,I=45,D=46}
local prefix={C='Ctrl+',A='Alt+',S='Shift+'}
for i,x in ipairs(items) do
 local m=#x.key==2 and x.key:sub(1,1) or ''
 local n=x.key:sub(-1)
 x.vk=m=='S' and (111+tonumber(n)) or keycode[n] or (96+tonumber(n))
 x.mod=m
 x.keytext=(prefix[m] or '')..(m=='S' and ('F'..n) or n=='I' and 'Ins' or n=='D' and 'Del' or ('Num '..n))
 S.keys[x.vk]=false
end

if host then paths(saveFolder(guid)) end
local profile=home..'PalDaily05-'..guid..'.ini'
local defaults={[1]=true,[3]=true,[4]=true,[5]=true,[17]=true,[18]=true,[19]=true,[26]=true,[27]=true,[28]=true,[29]=true}
local function eligible(i) return not items[i].once and i~=20 and i~=21 and i~=22 end
local prefs={}
local function loadPrefs()
 local d=fileRead(profile,4096) or ''
 for k,v in d:gmatch('([a-z]+%d*)=([%d%.%-]+)') do prefs[k]=tonumber(v) end
end
loadPrefs()
local waitConsent='备份暂停：等待房间稳定并确认同意'
local waitCharacter='备份暂停：请下坐骑并等待角色恢复'
local function backupPause()
 if host and not allowed() then return waitConsent end
 if Q(pc+0x338)~=pl then return waitCharacter end
end
local function backup(manual)
 if S.stopped or S.job then return end
 local idx=math.floor(os.time()/900)%6+1
 local slot=manual and os.date('%Y%m%d-%H%M%S') or 'auto'..idx
 S.job=coroutine.create(function() return snapshot(guid,slot,live) end)
 S.backnote.Caption=backupPause() or '备份校验中…'
end
local function save()
 local data={'version=3','follow='..(S.follow.Checked and 1 or 0),'backup='..(S.auto.Checked and 1 or 0)}
 for i,x in ipairs(items) do
  local c=S.marks[i]
  if c then
   if c.Checked and conflicts[i] and S.marks[conflicts[i]].Checked then status('常用项冲突，请只勾选一项  ·  '..x.label..' 和 '..items[conflicts[i]].label,true) return false end
   data[#data+1]='pick'..i..'='..(c.Checked and 1 or 0)
  end
  if x.v and not x.once then
   local v=tonumber(S.edits[i].Text)
   if not numeric(v,x.lo,x.hi) or ((i>=43 or i==20 or i==21) and v%1~=0) then status('输入超出范围  ·  '..x.label,true) return false end
   data[#data+1]='value'..i..'='..tostring(v)
  end
 end
 local ok=pcall(store,profile,table.concat(data,'\n')..'\n')
 status(ok and '已为当前世界保存常用项和参数。重新打开时所有修改仍然关闭。' or '无法保存配置，请检查本地目录',not ok)
 return ok
end
local function watched(i) return i==3 or (i>=26 and i<=32) end
local function wanted(i) return S.active[i] or S.pending[i] end
local function pending(i)
 S.pending[i]=true S.buttons[i].Caption=title(i)
end
local function toggle(i)
 if S.stopped or S.busy then return end
 if S.pending[i] then
  S.pending[i]=nil S.buttons[i].Caption=title(i)
  status('已取消等待  ·  '..items[i].label) return true
 end
 local ok,why=toggleRaw(i)
 if not ok and watched(i) and allowed() and S.follow.Checked and live() and Q(pc+0x338)==pl and (not items[i].v or numeric(tonumber(S.edits[i].Text),1,1000)) then
  pending(i) status('等待适用目标  ·  '..items[i].label..'    '..tostring(why))
 end
 return ok,why
end
local function clean()
 if S.busy or S.stopped then return end
 local n=reset()
 status('全部修改已关，等待已取消。跳过 '..n..' 处变化值。已获得的物品、点数与经验会保留。',n>0)
end
function Duo.poll()
 local k,g=Duo.read()
 local now=clockMs()
 if k~=Duo.key then
  if Duo.enabled or next(S.active) or next(S.pending) then clean() end
  Duo.key=k Duo.ready=false Duo.since=now
  S.consent.Checked=false S.consent.Enabled=false
 end
 if g and now-Duo.since>=1000 and not Duo.ready then
  Duo.ready=true S.consent.Enabled=true
 end
 local go=allowed()
 if not go then
  if Duo.enabled or next(S.active) or next(S.pending) then clean() end
  if not Duo.paused then status('已暂停。仅支持房主和一位朋友。双方同意后勾选上方，再手动开启。',true) end
  Duo.paused=true
 elseif Duo.paused then
  Duo.paused=false status('可以手动开启。要同步个人功能，请点击开启双人同步。')
 end
 Duo.paint()
 return go
end
function Duo.start()
 if S.stopped or S.busy or not host then return end
 if Duo.enabled then
  Duo.stop() Duo.paint() status('已关闭双人同步。房主开关及世界规则仍保留，全部关闭请按 Ctrl + F12。') return
 end
 local k,g=Duo.read()
 if not g or k~=Duo.key or not allowed() or not live() or Q(pc+0x338)~=pl then
  status('请双方下坐骑，等待角色载入并确认同意。',true) return
 end
 Duo.previous=g
 Duo.partner=setFor(g.pc,g.ps,g.pl,g.par,g.ind,g.ind+0x3e0,g.mv,g.inv,0,true)
 Duo.enabled=true S.sync.Caption='● 关闭双人同步'
 Duo.maintain(clockMs()) Duo.paint()
 status('双人同步实验版  /  请双方实际核对效果。关闭双人同步仍保留房主功能。')
end
local function master()
 if S.stopped or S.busy then return end
 check(live(),'请先连接本机世界')
 if not allowed() then clean() status('有同伴联机。征得同意后勾选右上角，本次连接有效',true) return end
 local any=false
 for i,c in pairs(S.marks) do if c.Checked and wanted(i) then any=true end end
 if not any and not save() then return end
 local n,p,f=0,0,0
 for i=1,48 do
  if S.marks[i] and S.marks[i].Checked then
   if any then
    if wanted(i) then toggle(i) n=n+1 end
   else
    toggle(i)
    if S.active[i] then n=n+1 elseif S.pending[i] then p=p+1 else f=f+1 end
   end
  end
 end
 status(any and ('已关常用项  '..n..' 项。其他单独开启的功能不变。') or ('常用项已开  '..n..' 项     等待装备或帕鲁  '..p..' 项     未开启  '..f..' 项'),f>0)
end
-- Match identities before refreshing. Never reapply an effect to an already modified value.
local function refreshRange(lo,hi,key,old)
 for i=lo,hi do
  if S.active[i] and old and old~=key then
   off(i)
   if S.follow.Checked then pending(i) end
  end
  if S.pending[i] then
   S.pending[i]=nil
   if key~='' and S.follow.Checked then
    local msg=S.last
    local ok=toggleRaw(i)
    if not ok then pending(i) end
    status(msg or '')
   elseif S.follow.Checked then pending(i) else S.buttons[i].Caption=title(i) end
  end
 end
end
local function refresh()
 if wanted(3) then refreshRange(3,3,Q(sv+0x108)>0 and 'shield' or '','shield') end
 if wanted(26) or wanted(27) or wanted(28) or wanted(29) or wanted(30) then
  local good,key,batch=pcall(palKey)
  if not good then key='' end
  S.batch=batch
  refreshRange(26,30,key,S.pkey)
  S.batch=nil S.pkey=key
 else S.pkey=nil end
 if wanted(31) or wanted(32) then
  local ok,key=pcall(gunKey)
  if not ok then key='' end
  refreshRange(31,32,key,S.gkey)
  S.gkey=key
 else S.gkey=nil end
end
local function protect()
 if not S.active[20] or B(pc+0x544)%2==0 then return end
 local hud=Q(pc+0x340)
 if cls(hud)~='BP_PalHUD_InGame_C' or not numeric(I(hud+0x408),1,32) then return end
 local t=ptr(hud+0x400)
 for j=0,I(hud+0x408)-1 do
  local ui=Q(t+8*j)
  if cls(ui)=='WBP_IngameMenu_WorkSpace_C' then
   local cn=Q(ui+0x610)
   if cls(cn)=='WBP_IngameCommonSelectNum_C' and Q(cn+0x5e0)==1 and Q(ui+0x610)==cn and Q(t+8*j)==ui then
    local limit=99
    if numeric(Q(cn+0x5c0),limit+1,0x7fffffffffffffff) then write('q',cn+0x5c0,limit) end
    if numeric(Q(cn+0x5a8),limit+1,0x7fffffffffffffff) then write('q',cn+0x5a8,limit) end
    if numeric(I(ui+0x660),limit+1,0x7fffffff) then write('i',ui+0x660,limit) end
   end
  end
 end
end
local function exitShared()
  if getOpenedProcessID()==pid and getAddressSafe(EXE)==base and (S.active[22] or S.active[21]) and Q(gi+0x4c8)==md then
   -- Restore the shared recipe table only. The building cache belongs to the old world.
   for _,id in ipairs({21,22}) do
    local e=S.active[id]
    if e then for j=#e.undo,1,-1 do if j>(e.craftCount or 0) then e.undo[j]=nil end end off(id) end
   end
  end
  if getOpenedProcessID()==pid and getAddressSafe(EXE)==base and obj(gi) and Q(gi+0x4c8)==md and Q(gi+0x5a0)==db and Q(gi+0x498)==cfg then
   for _,i in ipairs({8,18}) do
    local e=S.active[i]
    if e then
     local globals={}
     for _,u in ipairs(e.undo) do if u[2]~=opt+0x28 and u[2]~=opt+0x19c then globals[#globals+1]=u end end
     e.undo=globals off(i)
    end
   end
   for _,i in ipairs({9,10,20,43}) do if S.active[i] then off(i) end end
  end

end
local function stop()
 if S.stopped then return end
 S.stopped=true S.job=nil
 S.restoreWarning='无法核实还原结果，请双方重进世界。'
 if live() then
  reset()
  S.restoreWarning=nil
 else
  pcall(exitShared)
 end
 if Duo.skipped>0 or (S.hostSkipped or 0)>0 then
  S.restoreWarning=('本次连接跳过恢复：房主 %d 处、同伴 %d 处。'):format(S.hostSkipped or 0,Duo.skipped)
   ..(S.restoreWarning or '请双方重进世界。')
 end
end
local function tick()
 if S.busy or S.stopped then return end
 if not live() then stop() return end
 if host then
  local n=I(gs+0x2b0)
  if S.count~=n then S.count=n S.worldLabel.Caption='房主 · '..tostring(n)..' 人    '..worldName end
  if not Duo.poll() then
   if S.job then S.backnote.Caption=waitConsent end
   return
  end
 end
 if Q(pc+0x338)~=pl then
  if S.job then S.backnote.Caption=waitCharacter end
  if Duo.enabled or next(S.active) or next(S.pending) then clean() status('已切换角色，全部关闭。下坐骑后可重新开启。',true) end
  return
 end
 if getForegroundProcess()==pid then
  local function modifiers()
   return ((isKeyPressed(17) or isKeyPressed(162) or isKeyPressed(163)) and 'C' or '')..
    ((isKeyPressed(18) or isKeyPressed(164) or isKeyPressed(165)) and 'A' or '')..
    ((isKeyPressed(16) or isKeyPressed(160) or isKeyPressed(161)) and 'S' or '')
  end
  local m=modifiers()
  for vk,prev in pairs(S.keys) do
   local down=isKeyPressed(vk)
   if down and not prev then
    local chord=modifiers()
    if chord=='' then chord=m end
    local fallback=chord=='' and S.modTime and clockMs()-S.modTime<75
    if fallback then chord=S.lastMod end
    for i,x in ipairs(items) do if vk==x.vk and chord==x.mod then if not (x.once and fallback) then toggle(i) end break end end
   end
   S.keys[vk]=down
  end
  if m~='' then S.lastMod=m S.modTime=clockMs() end
  local f12=isKeyPressed(123)
  local f10=isKeyPressed(121)
  if m=='C' and f10 and not S.masterDown then master() end
  S.masterDown=f10
  if m=='C' and f12 and not S.clearDown then clean() end
  S.clearDown=f12
 end

 local now=clockMs()
 if S.auto.Checked and (not S.nextBackup or now>=S.nextBackup) then
  S.nextBackup=now+900000
  backup(false)
 elseif not S.auto.Checked then S.nextBackup=nil end
 if S.job then
  if S.backnote.Caption~='备份校验中…' then S.backnote.Caption='备份校验中…' end
  local ok,res=coroutine.resume(S.job)
  if not ok or coroutine.status(S.job)=='dead' then
   S.job=nil
   S.backnote.Caption=ok and ('已备份  '..os.date('%H:%M:%S')) or '备份失败，见下方'
   if not ok then status(tostring(res),true) else S.saved=res end
  end
 end
 if not S.nextRefresh or now>=S.nextRefresh then
  refresh() S.nextRefresh=now+650
 end
 protect()
 if Duo.enabled then Duo.maintain(now) Duo.paint() end
 for i,e in pairs(S.active) do
  if e.tick and not pcall(e.tick) then
   off(i)
   if watched(i) and S.follow.Checked then pending(i) else status(items[i].label..' 数据变化，已停止',true) end
  end
 end
end
S.stop=stop S.tick=tick S.reset=reset S.master=master S.clean=clean S.live=live S.toggle=toggle S.save=save


local form
if not desktopControl then
 form=createForm(false)
 form.Caption='幻兽帕鲁    ·    双人助手 · 测试版   v05.2'
 form.Color=0xf8f6f2
 form.Font.Name='Microsoft YaHei UI'
 local scale=math.min(math.max(1,getScreenDPI()/96),(getScreenWidth()-60)/1216,(getScreenHeight()-105)/866)
 local function px(n) return math.floor(n*scale+0.5) end
 form.ClientWidth=px(1216) form.ClientHeight=px(866) form.Position='poScreenCenter'
 S.form=form S.px=px
end
local function add(kind,id,x,y,w,h,caption,hint)
 if y>=55 then y=y+46 end
 if desktopControl then return desktopControl(kind,id,x,y,w,h,caption,hint) end
 local px=S.px
 local maker=({button=createButton,master=createButton,off=createButton,apply=createButton,edit=createEdit,check=createCheckBox})[kind] or createLabel
 local a=maker(form)
 a.Font.Name='Microsoft YaHei UI' a.Font.Height=-px(kind=='heading' and 21 or kind=='section' and 16 or 13)
 a.Font.Color=kind=='section' and 0x806516 or 0x554636
 if kind=='edit' then a.Text=caption else a.Caption=caption end
 a.setPosition(px(x),px(y)) a.setSize(px(w),px(h))
 if hint and #hint>0 then a.Hint=hint a.ShowHint=true end
 return a
end
add('heading','heading',20,12,315,36,'幻兽帕鲁   /   双人助手 · 测试版')
S.worldLabel=add('section','world',325,15,390,28,(host and '本机房主   ' or '单人   ')..worldName)
if host then
 S.consent=add('check','consent',730,15,470,30,'我和当前同伴均同意修改本次私人房间')
 S.consent.Checked=false S.consent.Enabled=false
 S.sync=add('button','bDuo',20,49,196,32,'开启双人同步')
 S.sync.Enabled=false S.sync.OnClick=Duo.start
 S.shared=add('note','shared',230,49,730,32,'等待一位朋友加入私人世界')
 add('warn','duolegend',963,49,243,32,'●双 已执行    ●候 同伴未就绪')
else
 add('note','alone',20,49,1170,32,'当前是单人世界。双人同步只在本机作为房主、恰好有一位同伴加入后可选。')
 add('note','tips',730,19,470,26,'勾选加入常用     ● 已开     等 待目标     写入项立即生效')
end
local groups={{1,14,'01    玩家与战斗'},{15,25,'02    背包、制作与时间'},{26,42,'03    帕鲁、成长与移动'},{43,48,'04    玩家属性'}}
for j,g in ipairs(groups) do
 local x=20+(j==4 and 0 or j-1)*397
 local y=j==4 and 534 or 55
 add('section','section'..j,x,y,330,26,g[3])
 for i=g[1],g[2] do
  local a=items[i]
  local xx=x
  local yy=y+29+32*(i-g[1])
  if j==4 and i>=46 then xx=xx+397 yy=yy-96 end
  if eligible(i) then
   local c=add('check','p'..i,xx,yy+3,20,24,'','常用清单  ·  '..a.label)
   c.Checked=prefs.version==3 and prefs['pick'..i]==1 or prefs.version~=3 and defaults[i]==true
   S.marks[i]=c
  end
  add('key','k'..i,xx+24,yy+4,98,25,a.keytext)
  local btn=add(a.once and 'apply' or 'button','b'..i,xx+124,yy,a.v and 184 or 261,29,title(i),a.note)
  btn.OnClick=function() toggle(i) end
  S.buttons[i]=btn
  if a.v then
   local v=prefs['value'..i]
   if a.once or not numeric(v,a.lo,a.hi) then v=a.v end
   S.edits[i]=add('edit','v'..i,xx+313,yy,72,29,tostring(v),a.lo..' ~ '..a.hi)
  end
 end
end
add('note','slotlabel',418,447,176,27,'Ctrl + Num 2    目标格号')
S.slotEdit=add('edit','slot',603,443,75,28,'1','左上角为第 1 格')
add('note','warn1',418,482,385,24,'背包从左上第 1 格起算。只改现有堆叠物品。')
add('warn','warn2',418,508,387,25,'免材料填 0。普通作业台限 99，仍须核对数量。')
S.follow=add('check','follow',816,637,193,30,'自动跟随武器和帕鲁')
S.follow.Checked=prefs.follow~=0
S.auto=add('check','auto',1012,637,188,30,'每 15 分钟备份')
S.auto.Checked=prefs.backup==1
S.backnote=add('note','backnote',818,674,372,26,'只备份当前世界的落盘存档')
add('master','master',20,678,220,43,'常用开关   Ctrl + F10').OnClick=master
add('off','off',251,678,210,43,'全部关闭   Ctrl + F12').OnClick=clean
add('button','save',472,678,150,43,'保存配置').OnClick=save
add('button','backup',632,678,153,43,'立即备份').OnClick=function() backup(true) end
add('button','folder',817,705,175,32,'查看备份').OnClick=function()
 local ok,err=pcall(ensureBackupDir)
 if not ok then status(tostring(err),true) return end
 shellExecute(backupDir)
end
add('off','disconnect',1007,705,190,32,'断开并还原').OnClick=function() if form then form.close() else S.disconnect=true end end
S.status=add('note','status',20,746,1176,30,'')
add('key','foot',20,784,1190,28,'STEAM   1.1.0.106683     /     单人或本机房主，部分效果影响整个房间     /     切换世界前请断开。关闭修改不会撤销已获得的物品、点数和进度。')
status('已连接，修改全部关闭。勾选左侧方框并按常用开关，或直接点击某一项。')
if form then
 local timer=createTimer(form,false)
 S.timer=timer timer.Interval=22
 form.OnClose=function()
  timer.Enabled=false
  local ok=pcall(stop)
  PalSolo11=nil
  if not ok or S.restoreWarning then showMessage(S.restoreWarning or '无法核实还原结果，请双方重进世界。') end
  return caFree
 end
 timer.OnTimer=function()
  local ok,why=pcall(tick)
  if not ok or S.stopped then
   timer.Enabled=false pcall(stop)
   status('连接已停止，请取消勾选后重连。'..tostring(why or ''),true)
   for _,b in pairs(S.buttons) do b.Enabled=false end
  end
 end
 form.show() timer.Enabled=true
end
PalSolo11=S
