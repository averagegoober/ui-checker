local G = require(script.Parent.Geometry)
local function span(poly,axis)
    local lo,hi = math.huge,-math.huge
    for _,p in ipairs(poly) do
        local v = p:Dot(axis)
        lo,hi = math.min(lo,v),math.max(hi,v)
    end
    return lo,hi
end

local function thickness(poly)
    local min = math.huge
    for i,p in ipairs(poly) do
        local edge = poly[i%#poly+1]-p
        if edge.Magnitude>.001 then
            local lo,hi = span(poly,Vector2.new(-edge.Y,edge.X).Unit)
            min = math.min(min,hi-lo)
        end
    end
    return min
end

local function order(a,b)
    if a.screen~=b.screen then return a.screen.DisplayOrder-b.screen.DisplayOrder end
    local x,y = a.original,b.original
    if a.screen.ZIndexBehavior==Enum.ZIndexBehavior.Sibling then
        local ancestors = {}
        while x~=a.screen do ancestors[x.Parent]=x x=x.Parent end
        while not ancestors[y.Parent] do y=y.Parent end
        x=ancestors[y.Parent]
        if not x:IsA("GuiObject") or not y:IsA("GuiObject") then return 0 end
    end
    return x.ZIndex-y.ZIndex
end

return function(c)
    local list = {}
    for _,r in ipairs(c.buttons) do
        c.step()
        local poly = G.clip(r.poly,c.bounds)
        if G.area(poly)>.01 then
            r.hit = poly
            r.left,r.right = span(poly,Vector2.xAxis)
            r.top,r.bottom = span(poly,Vector2.yAxis)
            table.insert(list,r)
        end
    end
    table.sort(list,function(a,b) return a.left<b.left end)
    for i,a in ipairs(list) do
        for j=i+1,#list do
            c.step()
            if c.full() then return end
            local b = list[j]
            if b.left>=a.right then break end
            if not (a.focus or b.focus) or b.top>=a.bottom or a.top>=b.bottom then continue end
            if a.gui:IsDescendantOf(b.gui) or b.gui:IsDescendantOf(a.gui) then continue end
            local intersection = G.clip(a.hit,b.hit)
            if G.area(intersection)<.1 or thickness(intersection)<=c.opt.tolerance then continue end
            local delta = order(a,b)
            local back,front = a,b
            if delta>0 or (delta==0 and a.key>b.key) then back,front=b,a end
            local note = delta==0 and "Intersects (draw order tied): " or "Covered by: "
            if not back.focus then back,front=front,back note="Intersects: " end
            local soft = delta==0 or a.screen~=b.screen or a.uncertain or b.uncertain
            c.add(back,"Overlap",front.key,soft and "Info" or "Warning",note..front.original:GetFullName(),
                "Separate the hit areas or hide the inactive layer.")
        end
    end
end
