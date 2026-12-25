local G = require(script.Parent.Geometry)
-- Compare like siblings. Abstain when there is no strict majority.
local function describe(value)
    if typeof(value)=="Color3" then return "#"..value:ToHex() end
    if typeof(value)=="Font" then
        return (value.Family:match("([^/]+)%.json$") or value.Family).." "..value.Weight.Name.." "..value.Style.Name
    end
    return tostring(value)
end

local function collect(group,r,individual)
    local o = r.original
    local function add(target,property,label,readOnly,count)
        local value = count or target[property]
        local column = group[label]
        if not column then
            column={entries={},counts={},max=0}
            group[label]=column
        end
        local key = tostring(value)
        local n = (column.counts[key] or 0)+1
        column.counts[key]=n
        if n>column.max then
            column.max,column.mode,column.key=n,value,key
        end
        table.insert(column.entries,{r=r,target=target,property=property,value=value,key=key,readOnly=readOnly})
    end
    if o.BackgroundTransparency<1 then add(o,"BackgroundColor3","Background") end
    if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
        if o.TextTransparency<1 and r.gui.ContentText~="" then
            add(o,"FontFace","Font")
            add(o,"TextColor3","Text color")
            if not o.TextScaled then add(o,"TextSize","Text size") end
        end
    elseif o:IsA("ImageButton") or o:IsA("ImageLabel") then
        if o.ImageTransparency<1 and o.Image~="" then add(o,"ImageColor3","Image tint") end
    end
    for _,class in ipairs({"UICorner","UIStroke","UIPadding"}) do
        local component,count = nil,0
        for _,child in ipairs(o:GetChildren()) do
            if child.ClassName==class then count+=1 component=child end
        end
        add(nil,nil,class.." count",true,count)
        if count~=1 then continue end
        if class=="UICorner" then
            local radius = component.TopLeftRadius
            if not individual then
                add(component,"CornerRadius","Corner radius")
            else
                for _,p in ipairs({"TopLeftRadius","TopRightRadius","BottomLeftRadius","BottomRightRadius"}) do
                    add(component,p,p)
                end
            end
        elseif class=="UIStroke" then
            for _,p in ipairs({"Enabled","Thickness","Color","Transparency","ApplyStrokeMode","LineJoinMode","StrokeSizingMode"}) do
                add(component,p,"Stroke "..p)
            end
        else
            for _,side in ipairs({"Left","Right","Top","Bottom"}) do
                add(component,"Padding"..side,"Padding "..side)
            end
        end
    end
end

return function(c)
    local groups = {}
    for _,r in ipairs(c.items) do
        c.step()
        if not r.poly or G.area(G.clip(r.poly,c.bounds))<1 then continue end
        local parent = r.original.Parent
        groups[parent]=groups[parent] or {}
        local class=r.original.ClassName
        local peers=groups[parent][class] or {}
        groups[parent][class]=peers
        table.insert(peers,r)
    end
    for _,classes in pairs(groups) do
        for _,peers in pairs(classes) do
            if #peers<3 then continue end
            local group={}
            local individual=false
            for _,r in ipairs(peers) do
                c.step()
                local u=r.original:FindFirstChildOfClass("UICorner")
                if u and (u.TopLeftRadius~=u.TopRightRadius or u.TopLeftRadius~=u.BottomLeftRadius or u.TopLeftRadius~=u.BottomRightRadius) then
                    individual=true
                    break
                end
            end
            for _,r in ipairs(peers) do c.step() collect(group,r,individual) end
            for label,col in pairs(group) do
                local n=#col.entries
                if n<3 or col.max<=n/2 or col.max==n then continue end
                for _,e in ipairs(col.entries) do
                    c.step()
                    if e.key==col.key or not e.r.focus then continue end
                    local edit
                    if not e.readOnly then
                        edit={target=e.target,property=e.property,before=e.value,after=col.mode,parent=e.target.Parent}
                    end
                    c.add(e.r,"Style",label.."="..col.key,"Info",
                        label.." is "..describe(e.value)..". Most siblings use "..describe(col.mode)..".",
                        "Match "..describe(col.mode).." if this difference is unintended.",edit)
                end
            end
        end
    end
end
