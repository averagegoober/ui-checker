-- Run from the Edit command bar with the imported UI Checker script selected.
local pluginRoot = game.Selection:Get()[1]
local scanner = require(pluginRoot.Scanner)
local options = {text=14,touch=44,tolerance=2,width=500,height=500}
local function scan(...)
    local rows = scanner.run({...},options,function() end,function() return true end)
    assert(not game.CoreGui:FindFirstChild("UICheckerPreview"))
    return rows
end
local function find(rows,kind,object,fragment)
    for _,r in ipairs(rows) do
        if r.kind==kind and (not object or r.object==object) and
            (not fragment or r.message:find(fragment,1,true)) then return r end
    end
end
local function make(parent,class,x,y,w,h)
    local o=Instance.new(class)
    o.Position=UDim2.fromOffset(x,y)
    o.Size=UDim2.fromOffset(w,h)
    o.Parent=parent
    return o
end
local s=Instance.new("ScreenGui")
local a=make(s,"TextButton",10,10,80,32)
local b=make(s,"TextButton",50,10,80,32)
local d=make(s,"TextButton",450,10,32,32)
a.Text=string.rep("overflow",10)
b.Text="B"
d.Text="D"
b.Rotation=15
b.ZIndex=2
local rows=scan(s)
assert(#find(rows,"Overflow",a).sizes==4)
assert(#find(rows,"Overlap",a).sizes==4)
assert(#find(rows,"Offscreen",d).sizes==1)
assert(#find(rows,"Touch",d).sizes==2)
assert(a.Text==string.rep("overflow",10) and a.Parent==s)
b.Visible=false
assert(not find(scan(s),"Overlap"))
b.Visible=true
b.Rotation=0
b.Parent=a
b.Position=UDim2.new()
assert(not find(scan(s),"Overlap"))
b.Parent=s
b.Position=UDim2.fromOffset(120,10)
d.Position=UDim2.fromOffset(230,10)
a.Text="A"
d.TextSize=22
for _,o in ipairs({a,b,d}) do
    local u=Instance.new("UICorner",o)
    local p=Instance.new("UIPadding",o)
    local stroke=Instance.new("UIStroke",o)
    if o==d then
        u.CornerRadius=UDim.new(0,14)
        p.PaddingRight=UDim.new(0,5)
        stroke.Thickness=4
        o.TextColor3=Color3.new(1,0,0)
        o.Font=Enum.Font.Code
    end
end
rows=scan(d)
for _,name in ipairs({"Font","Text size","Text color","Corner radius","Stroke Thickness","Padding Right"}) do
    local r=find(rows,"Style",d,name)
    assert(r and r.edit and #r.sizes==4,name)
end
for _,r in ipairs(rows) do assert(r.object==d) end
local frame=make(s,"Frame",10,150,150,60)
frame.ClipsDescendants=true
local t=make(frame,"TextLabel",80,10,130,25)
t.Text="Clipped"
t.TextSize=20
assert(find(scan(s),"Overflow",t,"ancestor"))
frame.Visible=false
assert(not find(scan(s),"Overflow",t))
frame.Visible=true
t.Position=UDim2.new()
t.TextScaled=true
t.Size=UDim2.fromOffset(80,8)
assert(find(scan(s),"Overflow",t,"Scaled"))
local second=Instance.new("ScreenGui")
second.DisplayOrder=10
local cover=make(second,"TextButton",10,10,80,32)
cover.Name="Cover"
assert(find(scan(second,s),"Overlap",a,"Cover"))
second.Enabled=false
assert(not find(scan(second,s),"Overlap"))
local ok=pcall(scanner.run,{s},options,function() end,function() return false end)
assert(not ok and not game.CoreGui:FindFirstChild("UICheckerPreview"))
s:Destroy()
second:Destroy()
print("UI Checker regression tests passed")
