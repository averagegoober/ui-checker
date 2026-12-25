local Scanner = require(script.Parent.Scanner)
local Selection = game:GetService("Selection")
local studio = settings().Studio
local kinds = {"All","Overflow","Overlap","Offscreen","Touch","Style"}
local fields = {{"text","Text min",14},{"tolerance","Overlap tolerance",2},
    {"touch","Button min",44},{"width","Custom width",0},{"height","Custom height",0}}
local fix = require(script.Parent.Fix)
return function(plugin,dock)
    local colors = Enum.StudioStyleGuideColor
    local bindings = setmetatable({},{__mode="k"})
    local function paint(o,role)
        o.BackgroundColor3 = studio.Theme:GetColor(colors[role])
        if o:IsA("TextButton") or o:IsA("TextLabel") or o:IsA("TextBox") then
            o.TextColor3 = studio.Theme:GetColor(colors.MainText)
        end
    end
    local function make(parent,class,role,height,text)
        local o = Instance.new(class)
        o.Size = UDim2.new(1,0,0,height)
        o.BorderSizePixel = 0
        if text then
            o.Text = text
            o.Font = Enum.Font.SourceSans
            o.TextSize = 16
            o.TextWrapped = true
            if class=="TextBox" then o.ClearTextOnFocus = false end
            if height==0 then
                o.AutomaticSize = Enum.AutomaticSize.Y
                o.TextXAlignment = Enum.TextXAlignment.Left
                local pad = Instance.new("UIPadding",o)
                pad.PaddingLeft,pad.PaddingRight = UDim.new(0,8),UDim.new(0,8)
                pad.PaddingTop,pad.PaddingBottom = UDim.new(0,7),UDim.new(0,7)
            end
        end
        bindings[o] = role
        paint(o,role)
        o.Parent = parent
        return o
    end
    local connection = studio.ThemeChanged:Connect(function()
        for o,role in pairs(bindings) do if o.Parent then paint(o,role) end end
    end)
    local function stack(parent,horizontal)
        local layout = Instance.new("UIListLayout",parent)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Padding = UDim.new(0,5)
        if horizontal then layout.FillDirection = Enum.FillDirection.Horizontal end
    end
    local function row(parent,n)
        local bar = make(parent,"Frame","MainBackground",30)
        stack(bar,true)
        return function(label,fn,class)
            local o = make(bar,class or "TextButton",class=="TextLabel" and "MainBackground" or "Button",30,label)
            o.Size = UDim2.new(1/n,-5,1,0)
            if fn then o.Activated:Connect(fn) end
            return o
        end
    end
    local panel = make(dock,"ScrollingFrame","MainBackground",0)
    panel.Size = UDim2.fromScale(1,1)
    panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
    panel.CanvasSize = UDim2.new()
    panel.ScrollBarThickness = 6
    local pad = Instance.new("UIPadding",panel)
    pad.PaddingLeft,pad.PaddingTop,pad.PaddingRight = UDim.new(0,10),UDim.new(0,10),UDim.new(0,14)
    stack(panel)
    local alive,busy,mark,cancel = true,false,nil,false
    local function clear()
        if mark then mark:Destroy() mark=nil end
    end
    plugin.Unloading:Connect(function() alive=false clear() connection:Disconnect() end)
    local function locate(o)
        clear()
        if not o:IsDescendantOf(game) then return end
        Selection:Set({o})
        local screen = o:FindFirstAncestorWhichIsA("ScreenGui")
        if not screen then return end
        local h = Instance.new("ScreenGui")
        mark = h
        h.Archivable = false
        h.Name = "UICheckerSelection"
        h.ScreenInsets = screen.ScreenInsets
        h.DisplayOrder = 100000
        h.Parent = game:GetService("CoreGui")
        local f = Instance.new("Frame",h)
        f.BackgroundTransparency = .83
        f.BackgroundColor3 = Color3.fromRGB(255,163,38)
        f.BorderSizePixel = 0
        local stroke = Instance.new("UIStroke",f)
        stroke.Thickness,stroke.Color = 3,f.BackgroundColor3
        local v = h.AbsoluteSize
        local size = o.AbsoluteSize
        local pos = o.AbsolutePosition-h.AbsolutePosition
        f.Size = UDim2.fromOffset(math.clamp(size.X,8,math.max(8,v.X)),math.clamp(size.Y,8,math.max(8,v.Y)))
        f.Position = UDim2.fromOffset(math.clamp(pos.X,0,math.max(0,v.X-8)),math.clamp(pos.Y,0,math.max(0,v.Y-8)))
        f.Rotation = o.AbsoluteRotation
        task.delay(2,function() if mark==h then clear() end end)
    end
    local prefix = "UIChecker"..game.GameId.."p"..game.PlaceId
    local function read(key)
        local ok,value = pcall(function() return plugin:GetSetting(prefix..key) end)
        return ok and type(value)=="table" and value or {}
    end
    local saved,ignored = read("Options"),{}
    for _,key in ipairs(read("Ignored")) do ignored[key]=true end
    local results,index,page,scope = {},1,1,{}
    local scan,render
    local controls = row(panel,3)
    local run = controls("Scan",function()
        if busy then cancel=true else scan(Selection:Get()) end
    end)
    local filter
    filter = controls("All",function()
        index = index%#kinds+1
        filter.Text = kinds[index]
        page=1
        render()
    end)
    local status
    local function persist()
        local list = {}
        for key in pairs(ignored) do table.insert(list,key) end
        if not pcall(function() plugin:SetSetting(prefix.."Ignored",list) end) then status.Text="Unable to save ignores" end
    end
    controls("Reset ignores",function() ignored={} persist() render() end)
    local inputs,settingsRows = {},{}
    local settingsButton
    settingsButton = row(panel,1)("Show thresholds and custom size",function()
        local visible = not settingsRows[1].Visible
        for _,bar in ipairs(settingsRows) do bar.Visible=visible end
        settingsButton.Text=visible and "Hide settings" or "Show thresholds and custom size"
    end)
    for _,field in ipairs(fields) do
        local pair = row(panel,2)
        local bar = pair(field[2],nil,"TextLabel").Parent
        bar.Visible=false
        table.insert(settingsRows,bar)
        inputs[field[1]] = pair(tostring(saved[field[1]] or field[3]),nil,"TextBox")
    end
    status = make(panel,"TextLabel","MainBackground",0,"Select UI or clear selection for StarterGui. Values in pixels.")
    local nav = row(panel,3)
    nav("Previous",function() page=math.max(1,page-1) render() end)
    local count = nav("0 issues",nil,"TextLabel")
    nav("Next",function() page+=1 render() end)
    local body = make(panel,"Frame","MainBackground",0)
    body.AutomaticSize = Enum.AutomaticSize.Y
    render = function()
        body:ClearAllChildren()
        stack(body)
        local ordered = {}
        for _,level in ipairs({"Error","Warning","Info"}) do
            for _,r in ipairs(results) do
                if r.level==level and not ignored[r.key] and (index==1 or r.kind==kinds[index]) then
                    table.insert(ordered,r)
                end
            end
        end
        local pages = math.max(1,math.ceil(#ordered/20))
        page = math.min(page,pages)
        count.Text = #ordered.." results  ·  "..page.."/"..pages
        local last
        for i=(page-1)*20+1,math.min(page*20,#ordered) do
            local r = ordered[i]
            if last~=r.level then
                last=r.level
                local title = make(body,"TextLabel","Titlebar",25,string.upper(last))
                title.Font = Enum.Font.SourceSansBold
            end
            local button = make(body,"TextButton","Button",0,r.kind.."  /  "..r.path.."\n"..r.message.."\n"..table.concat(r.sizes,", ").."\nTry: "..r.fix)
            button.Activated:Connect(function() locate(r.object) end)
            local action = row(body,r.edit and 2 or 1)
            action("Ignore",function() ignored[r.key]=true persist() render() end)
            if r.edit then
                action("Fix "..r.edit.property,function()
                    if busy then return end
                    local ok,err=pcall(fix,r)
                    if ok then scan(scope) else status.Text=tostring(err) end
                end)
            end
        end
    end
    scan = function(selection)
        if busy then return end
        local opt = {}
        for k,input in pairs(inputs) do
            local value = tonumber(input.Text)
            if not value or value<0 or value>8192 or value%1~=0 then
                status.Text="Enter whole pixels from 0 to 8192."
                return
            end
            opt[k]=value
        end
        pcall(function() plugin:SetSetting(prefix.."Options",opt) end)
        busy,run.Text,scope,cancel = true,"Cancel",selection,false
        clear()
        results,page = {},1
        render()
        local ok,data,skips,capped = pcall(Scanner.run,scope,opt,function(s) status.Text=s end,function() return alive and not cancel end,plugin.Unloading)
        if not alive then return end
        busy,run.Text = false,"Scan"
        if ok then
            results=data
            status.Text=capped and "10,000 issue limit reached. Select a smaller branch." or "Scan complete. "..skips.." non-archivable skips. Click a result to locate."
            render()
        else status.Text=tostring(data) end
    end
end
