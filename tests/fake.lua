local conn=A(60,'NetConnection')
M[driver+0xa0]=driver+0x600 M[driver+0x600]=conn M[conn+0x58]=driver M[conn+0x30]=pc+delta
M[pc+0x338]=pl
local function guest(p,c,fields)
 types[p+delta]=c
 for o,v in pairs(fields) do M[p+delta+o]=v end
end
guest(pc,'BP_PalPlayerController_C',{[0x330]=conn,[0x518]=conn,[0x298]=ps+delta,[0x2d0]=pl+delta})
guest(ps,'BP_PalPlayerState_C',{[0x140]=pc+delta,[0x308]=pl+delta,[0x638]=inv+delta})
guest(pl,'PalPlayerCharacter',{[0x2b0]=ps+delta,[0x2c8]=pc+delta,[0x638]=par+delta,[0x320]=mv+delta})
guest(par,'PalCharacterParameterComponent',{[0x178]=ind+delta})
guest(ind,'PalIndividualCharacterParameter',{[0x328]=pl+delta,[0x490]=1,[0x400]=5})
guest(inv,'BP_PalPlayerInventoryData_C',{})
guest(mv,'PalCharacterMovementComponent',{})
local now=100
local function getTickCount()return now end
local function paths()end
local function saveFolder()end
local home,guid,worldName,backupDir='','01','demo','demo'
local function fileRead() return '' end
local function store()return true end
local function getForegroundProcess()return 0 end
local pressed={}
local function isKeyPressed(v)return pressed[v]==true end
local controls={}
local function desktopControl(kind,id,x,y,w,h,caption,hint)
 assert(not controls[id] and y+h<=866 and x+w<=1216,id)
 local a={Font={},Text=caption,Caption=caption,Enabled=true,Checked=false}
 controls[id]=a
 return a
end
