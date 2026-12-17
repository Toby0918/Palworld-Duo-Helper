-- Offline only. No game process, no clients and no replication model.
local M,types,names,regions={}, {},{},{}
local function at(n,region,kind)
 local p=n*0x10000 regions[n]=region types[p]=kind return p
end
local function H0(n,c) return at(n,'房主',c) end
local function G0(n,c) return at(n,'同伴',c) end
local function A(n,c) return at(n,'规则',c) end
local function T(n,c) return at(n,'主机数据表',c) end
local function check(v,msg) assert(v,msg) return v end
local function get(a) return M[a] or 0 end
local Q,I,F,B,H=get,get,get,get,get
local function valid(p) return p~=nil and p>0 end
local obj=valid
local function cls(p) return types[p] end
local function expect(p,c) assert(cls(p)==c,c) return p end
local function isa(p,c) return cls(p)==c end
local function nm(k) return names[k] end
local function ptr(a) assert(valid(Q(a)),a) return Q(a) end
local function name(p) return names[p] end
local written={}
local function put(a,v)
 local r=assert(regions[a//65536],a)
 written[r]=true M[a]=v return true
end
local W,R={},{}
for _,k in ipairs({'b','h','i','q','f'}) do W[k]=put R[k]=get end
local pid,host=1,true
local function getOpenedProcessID()return 1 end
local function live()return true end
local pl,par,ps,pc,mv,inv,tech,ind,lp=H0(1),H0(2),H0(3),H0(4),H0(5),H0(6),H0(7),H0(8),H0(9)
local sv=ind+0x3e0
local bag,slot,gun,shoot,dyn=H0(10,'PalItemContainer'),H0(11,'PalItemSlot'),H0(12,'PalWeaponBase'),H0(13,'PalShooterComponent'),H0(14,'PalDynamicWeaponItemDataBase')
local ot,team,handle,member=H0(15,'PalPlayerOtomoData'),H0(16),H0(17,'PalIndividualCharacterHandle'),H0(18,'PalIndividualCharacterSlot')
local pet,actor,control,pcp,ss,sk=H0(19,'PalIndividualCharacterParameter'),H0(20,'PalCharacter'),H0(21),H0(22,'PalCharacterParameterComponent'),H0(23,'PalActiveSkillSlot'),H0(24,'PalActiveSkill')
local opt,rep,ws,gs,driver,mode,w=A(30),at(31,'复制配置'),A(32),A(33),A(34),A(35),A(36)
local md,db,gi,cfg,bo,dm=T(40),T(41),T(42),T(43),T(44,'PalBuildOperator'),T(45,'PalBuildObjectDataMap')
local cm,mm,cmgr,im=A(37),A(38),A(39),A(46)
local function sub(_,n)return assert(({CharacterManager=cm,MapObjectManager=mm,CharacterContainerManager=cmgr,ItemContainerManager=im})[n]) end
M[pc+0x330]=lp M[lp+0x30]=pc M[gs+0x298]=mode
for _,p in ipairs({pc,pl,gs,ps}) do M[p+0x150]=3 end
M[sv+0x78]=10 M[sv+0x108]=12 M[sv+0x16c]=100 M[sv+0x120]=1000 M[ind+0x3d1]=1
M[pl+0x1240]=H0(25,'PalBodyTemperatureComponent') M[H0(26)+1]=1 M[M[pl+0x1240]+0x158]=1
M[pl+0x64]=1 M[ws+0x3c8]=1 M[inv+0x184]=10
for _,o in ipairs({0x1f8,0x1180,0x2338,0x233c,0x2340}) do M[mv+o]=100 end
for _,o in ipairs({0x1c,0x20,0x24,0x28,0x38,0x3c,0x40,0x44,0x78,0xc8,0x19c,0x1a8}) do M[opt+o]=1 M[rep+o]=1 end
M[cfg+0x380]=1
M[pl+0xc60]=shoot M[shoot+0x5e0]=gun M[gun+12]=12 M[gun+0x688]=dyn M[gun+0x738]=22 M[gun+0x3a3]=1 M[dyn+0xac]=10 M[gun+0x4e4]=12
M[bag+0x70]=bag+0x500 M[bag+0x500]=slot M[bag+0x78]=1 M[bag+0xb0]=1 M[slot+0x12c]=22 M[slot+0x154]=5
M[ps+0x628]=ot M[team+0x80]=team+0x500 M[team+0x500]=member M[team+0x88]=1 M[member+0x60]=handle
M[handle+0x58]=11 M[handle+0x60]=1 M[pet+0x340]=11 M[pet+0x348]=1
M[pet+0x458]=5 M[pet+0x54c]=100 M[pet+0x500]=100 M[pet+0x328]=actor M[actor+0x638]=pcp M[pcp+0x178]=pet M[actor+0x64]=1
M[actor+0x2c8]=control M[control+0x400]=ss M[ss+0x28]=actor M[ss+0x30]=ss+0x500 M[ss+0x38]=1 M[ss+0x58]=1 M[ss+0x5c]=128 M[ss+0x40]=1 M[ss+0x508]=sk M[sk+0x68]=2
local delta=100*65536
for i=1,26 do G0(i+100,types[i*65536]) end
local mirror={}
for a,v in pairs(M) do if regions[a//65536]=='房主' then mirror[a+delta]=regions[v//65536]=='房主' and v+delta or v end end
for k,v in pairs(mirror) do M[k]=v end
M[handle+delta+0x58]=12 M[pet+delta+0x340]=12
M[gs+0x2a8]=gs+0x600 M[gs+0x600]=ps+delta M[gs+0x608]=ps M[gs+0x2b0]=2 M[driver+0xa8]=1
M[cm+0x100]=cm+0x600 M[cm+0x108]=2 M[cm+0x630]=pet+delta M[cm+0x670]=pet
local function pairmap(root,ownerKey,p1,p2)
 M[root]=root+0x600 M[root+8]=2
 for j,target in ipairs({p2,p1}) do
  local key=j+70
  local a=root+0x600+(j-1)*32
  M[a]=key M[a+16]=target M[target+0x38]=key
  M[ownerKey+(j==1 and delta or 0)]=key
 end
end
types[team]='PalIndividualCharacterContainer' types[team+delta]=types[team]
pairmap(cmgr+0x90,ot+0x28,team,team+delta)
pairmap(im+0x98,inv+0x100,bag,bag+delta)
M[gi+0x2028]=gi+0x3000 M[gi+0x3030]=gi+0x4000 M[gi+0x3038]=1
M[gi+0x4000]=22 M[gi+0x4008]=T(54,'PalStaticItemDataBase') M[54*65536+0x78]=999999 names[22]='Money'
for n=19,24 do regions[n]='房主帕鲁' regions[n+100]='同伴帕鲁' end
local t=cfg+0x2000 M[cfg+0x14d0]=t M[cfg+0x14d8]=10 M[t]=1 M[t+4]=7 M[t+144]=10 M[t+148]=64
M[gi+0x528]=gi+0x2000 M[gi+0x20e0]=1 names[1]='Wood' names[2]='Workbench'
local function tab(n,p,lab)
 local z=T(n,'DataTable') names[z]=lab M[p]=z M[z+0x30]=z+0x500 M[z+0x38]=1 M[z+0x508]=z+0x600
 return z+0x600
end
local cr=tab(50,md+0x38,'DT_ItemRecipeDataTable')
local bu=tab(51,md+0x78,'DT_BuildObjectDataTable')
local dr=tab(52,db+0xe8,'DT_PalDropItem')
tab(53,db+0xd0,'DT_PalPlayerParameter')
M[dr+0x14]=1 M[dr+0x1c]=30 M[cr+0x14]=200 M[cr+0x24]=1 M[cr+0x2c]=5
M[mm+0x2b0]=bo M[bo+0xa8]=dm M[dm+0x28]=dm+0x600 M[dm+0x30]=1 M[dm+0x600]=2 M[dm+0x610]=2
for _,r in ipairs({bu,dm+0x608}) do M[r+0x24]=50 M[r+0x34]=1 M[r+0x3c]=3 end
--ORIGINAL
S.consent={Checked=false}
assert(localPlayer() and not allowed())
S.consent.Checked=true assert(allowed())
S.slot=1
local baseline=M
local results={}
for i,x in ipairs(items) do
 M=setmetatable({},{__index=baseline}) written={}
 if i==31 then M[slot+0x12c]=25 M[gun+0x738]=25 end
 local e={undo={}}
 local ok,err=pcall(x.fn,e,x.v)
 assert(ok,i..' '..tostring(err))
 if i==26 then M[pet+0x458]=3 end
 if e.tick then e.tick() end
 local r={} for k in pairs(written) do r[#r+1]=k end table.sort(r)
 assert(#r>0,'empty '..i)
 assert(not written['同伴'] and not written['复制配置'] and ((not not written['同伴帕鲁'])==(i==39)))
 results[i]=table.concat({i,x.key,x.label,table.concat(r,' + ')},'\t')
end
return table.concat(results,'\n')
