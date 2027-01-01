local function call(...)
 local ok,res=native(...)
 if ok then return res end
 error(res or '本机接口异常',2)
end
local function lines(k,path)
 local res={}
 for s in call(k,path):gmatch('[^\n]+') do res[#res+1]=s end
 return res
end
function getDirectoryList(p) return lines('dirs',p) end
function getFileList(p) return lines('files',p) end
function fileExists(p) return call('exists',p) end
function getProcessIDFromProcessName(n) return call('find',n) end
function openProcess(pid) return call('connect',pid) end
function getOpenedProcessID() return call('pid') end
function getAddressSafe(exe) return call('base') end
function getForegroundProcess() return call('front') end
function isKeyPressed(v) return call('down',v) end
function readBytes(a,n,t)
 local b=call('read',a,n)
 if b then if t then return {b:byte(1,n)} else return b:byte(1) end end
end
local function rw(f)
 local n=string.packsize(f)
 return function(a)
  local b=call('read',a,n)
  if b then return (string.unpack(f,b)) end
 end,function(a,v) return call('write',a,string.pack(f,v)) end
end
readInteger,writeInteger=rw('<I4')
readSmallInteger,writeSmallInteger=rw('<I2')
readFloat,writeFloat=rw('<f')
readQword,writeQword=rw('<i8')
writeBytes=function(a,v) return call('write',a,string.char(v)) end
function readString(a,n,wide)
 if wide then return call('wide',a,n) end
end
function shellExecute(p) return call('folder',p) end
function showMessage(s) call('msg',s) end
local controls={}
local function desktopControl(kind,id,x,y,w,h,label,hint)
 call('create',kind,id,x,y,w,h,label,hint or '')
 local c={Font=setmetatable({}, {__newindex=function(t,k,v) call('set',id,k,v) end})}
 controls[id]=c
 return setmetatable(c,{
 __index=function(t,k) return call('get',id,k) end,
 __newindex=function(t,k,v)
  if k=='OnClick' then rawset(t,k,v) else call('set',id,k,v) end
 end})
end
function desktopClick(id) local c=controls[id] if c and c.OnClick then c.OnClick() end end
function getTickCount() return call('time') end
function desktopTimer() if PalSolo11 then PalSolo11.tick() if PalSolo11.stopped then call('halt') end end end
function desktopClose() if PalSolo11 then
 PalSolo11.stop()
 if PalSolo11.restoreWarning then call('restoreWarning',PalSolo11.restoreWarning) end
end end
