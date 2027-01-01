assert(not Duo.enabled and not S.sync.Enabled and not S.consent.Enabled and not next(S.active))
tick() now=1200 tick()
assert(localPlayer() and not allowed() and Duo.ready and S.consent.Enabled,S.last)
S.sync.OnClick() assert(not Duo.enabled)
assert(not toggle(1) and not toggle(3) and not next(S.active) and not next(S.pending))
local snapshots=0
snapshot=function()
 coroutine.yield()
 snapshots=snapshots+1
 return 'test'
end
controls.backup.OnClick()
tick()
assert(S.backnote.Caption:find('确认同意') and not next(S.active) and snapshots==0)
S.consent.Checked=true tick() assert(allowed() and S.sync.Enabled)
assert(S.backnote.Caption:find('校验中'))
M[pc+0x338]=0 tick()
assert(S.backnote.Caption:find('下坐骑') and snapshots==0)
M[pc+0x338]=pl S.consent.Checked=false tick()
assert(S.backnote.Caption:find('确认同意') and not next(S.active))
controls.backup.OnClick()
S.consent.Checked=true tick() tick()
assert(not S.job and snapshots==1)
S.slot=1
local baseline=M
local results={}
local count=0
local function fresh(i)
 M=setmetatable({},{__index=baseline}) written={}
 if i==31 then M[slot+0x12c]=25 M[gun+0x738]=25 end
end
for i,x in ipairs(items) do
 fresh(i)
 assert(toggle(i),i..' '..S.last)
 if i==26 then M[pet+0x458]=3 end
 if S.active[i] and S.active[i].tick then S.active[i].tick() end
 local r={} for k in pairs(written) do r[#r+1]=k end table.sort(r)
 assert(#r>0,'empty '..i)
 assert(not written['同伴'] and not written['复制配置'] and ((not not written['同伴帕鲁'])==(i==39)),i)
 clean()
 fresh(i)
 S.sync.OnClick() assert(Duo.enabled,S.last)
 assert(toggle(i),i..' '..S.last)
 if i==26 then M[pet+0x458]=3 M[pet+delta+0x458]=3 end
 if i==2 then M[sv+delta+0x78]=3 end
 now=now+900 tick()
 if Duo.supported[i] then
  count=count+1
  assert(not x.once and Duo.fx[i] and not Duo.wait[i],i..' '..tostring(Duo.wait[i]))
  assert(written[i>=26 and i<=30 and '同伴帕鲁' or '同伴'],i..' no peer write')
  assert(S.buttons[i].Caption:find('●双'),i)
  if i==31 then assert(M[slot+delta+0x154]==5) end
  if i==2 then assert(M[sv+delta+0x78]==10) end
  local u=Duo.fx[i].undo
  assert(toggle(i))
  for _,a in ipairs(u) do assert(same(a[1],M[a[2]],a[3]),i..' undo') end
 else
  assert(not next(Duo.fx) and not written['同伴'] and ((not not written['同伴帕鲁'])==(i==39)),i)
 end
 clean() assert(not Duo.enabled and not next(Duo.fx) and not next(S.active) and not next(Duo.wait))
 results[i]=table.concat({i,x.keytext,x.label,table.concat(r,' + '),Duo.supported[i] and '双人' or '原范围',x.note or '',x.v or ''},'\t')
end
assert(count==20)
fresh()
assert(toggle(1)) assert(not written['同伴'])
S.sync.OnClick() assert(Q(par+delta+0xcb)==1)
S.sync.OnClick() assert(Q(par+delta+0xcb)==0 and Q(par+0xcb)==1)
S.sync.OnClick() S.consent.Checked=false tick()
assert(not Duo.enabled and not next(S.active) and Q(par+delta+0xcb)==0 and Q(par+0xcb)==0)
S.consent.Checked=true tick() S.sync.OnClick()
M[sv+delta+0x108]=0 assert(toggle(3)) assert(Duo.wait[3] and not Duo.fx[3])
M[sv+delta+0x108]=30 now=now+900 tick()
assert(Duo.fx[3] and M[sv+delta+0x100]==30)
M[ps+delta+0x294]=999 M[sv+delta+0x100]=5
tick() assert(not Duo.enabled and not S.consent.Checked and M[sv+delta+0x100]==5)
now=now+1500 tick() assert(not allowed())
S.consent.Checked=true tick() S.sync.OnClick() assert(toggle(1))
M[gs+0x2b0]=3 M[driver+0xa8]=2 tick()
assert(not allowed() and not Duo.enabled and not next(S.active) and not S.consent.Checked and not S.sync.Enabled and Duo.skipped==0 and Q(par+delta+0xcb)==0)
fresh() M[gs+0x2b0]=1 M[gs+0x600]=ps M[driver+0xa8]=0 tick()
assert(allowed() and not S.sync.Enabled) assert(toggle(1))
fresh() tick() assert(not next(S.active) and not allowed())
now=now+1200 tick() S.consent.Checked=true tick() S.sync.OnClick()
getForegroundProcess=function()return pid end
pressed={[97]=true} tick() assert(Duo.fx[1]) pressed={} tick()
pressed={[17]=true,[123]=true} tick() assert(not next(S.active) and not Duo.enabled)
pressed={} tick()
pressed={[17]=true,[121]=true} tick() assert(S.active[1] and not Duo.enabled) pressed={} tick() clean()
S.sync.OnClick() assert(toggle(3)) M[sv+delta+0x108]=0 now=now+900 tick() assert(Duo.wait[3])
M[sv+delta+0x108]=35 now=now+900 tick() assert(Duo.fx[3] and not Duo.wait[3]) clean()
S.sync.OnClick() assert(toggle(1)) M[conn+12]=999 tick()
assert(Duo.skipped==2 and Q(par+delta+0xcb)==1 and not S.consent.Checked and not Duo.enabled)
fresh() tick() now=now+1300 tick() S.consent.Checked=true tick()
S.sync.OnClick() assert(toggle(1)) M[pc+delta+0x518]=0 tick() assert(not allowed() and not S.consent.Checked)
host=false assert(allowed()) assert(toggle(1)) assert(not Duo.enabled) clean()
-- A new pair stabilizes across wrap; periodic work must remain scheduled.
host=true fresh()
now=0xffffffff-500
tick()
now=498 tick() assert(not Duo.ready)
now=499 tick() assert(Duo.ready)
S.consent.Checked=true tick() S.sync.OnClick()
now=0xffffffff-40 tick()
S.auto.Checked=true tick()
local refreshAt,pinAt=S.nextRefresh,Duo.nextPin
pressed={[17]=true} tick()
now=40 pressed={[97]=true} tick()
assert(S.active[1] and Duo.fx[1]) -- stale Ctrl must not modify the chord
pressed={} tick()
assert(snapshots==2 and S.nextRefresh==refreshAt and Duo.nextPin==pinAt)
now=659 tick()
assert(S.nextRefresh>refreshAt and Duo.nextPin>pinAt)
now=899958 tick() assert(not S.job)
now=899959 tick() assert(S.job)
tick() tick() assert(snapshots==3 and not S.job)
now=1799959 tick() tick() assert(snapshots==4)
clean()
controls.backup.OnClick()
live=function() return false end
stop()
controls.backup.OnClick()
assert(not S.job and S.restoreWarning:find('无法核实'))
return table.concat(results,'\n')
