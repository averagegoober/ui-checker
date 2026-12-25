local G = require(script.Parent.Geometry)
local overflow = require(script.Parent.Overflow)
local overlap = require(script.Parent.Overlap)
local offscreen = require(script.Parent.Offscreen)
local touch = require(script.Parent.Touch)
local style = require(script.Parent.Style)
local S = {}
function S.sizes(opt)
    local sizes = {}
    local function add(label,x,y,touch)
        table.insert(sizes,{name=label.." "..x.."x"..y,size=Vector2.new(x,y),touch=touch})
    end
    add("Phone",390,844,true)
    add("Tablet",1024,768,true)
    add("Desktop",1920,1080,false)
    if opt.width>0 or opt.height>0 then
        assert(opt.width>0 and opt.height>0,"Set both custom dimensions, or zero for both.")
        add("Custom",opt.width,opt.height,true)
    end
    return sizes
end

local function scope(selected)
    local screens,seen = {},{}
    local function include(s)
        if s and s.Enabled and not seen[s] then
            seen[s] = true
            table.insert(screens,s)
        end
    end
    if #selected == 0 then
        for _,s in ipairs(game.StarterGui:GetDescendants()) do
            if s:IsA("ScreenGui") then include(s) end
        end
    else
        for _,o in ipairs(selected) do
            if o:IsA("ScreenGui") then include(o)
            elseif o:IsA("GuiObject") then include(o:FindFirstAncestorWhichIsA("ScreenGui")) end
        end
    end
    return screens
end

function S.run(selected,opt,progress,alive,unloading)
    local screens = scope(selected)
    assert(#screens>0,"Select UI in an enabled ScreenGui or clear selection to scan StarterGui.")
    local results,lookup,skipped = {},{},0
    local capped = false
    local deadline = os.clock()+.005
    local function step()
        if os.clock()>deadline then
            task.wait()
            assert(alive(),"Scan cancelled")
            deadline = os.clock()+.005
        end
    end
    local host = Instance.new("ScreenGui")
    host.Name = "UICheckerPreview"
    host.Archivable = false
    host.ScreenInsets = Enum.ScreenInsets.None
    local cleanup = unloading and unloading:Connect(function() host:Destroy() end)
    local ok,err = pcall(function()
        host.Parent = game:GetService("CoreGui")
        for _,device in ipairs(S.sizes(opt)) do
            progress("Checking "..device.name)
            local root = Instance.new("Frame")
            root.Size = UDim2.fromOffset(device.size.X,device.size.Y)
            root.Position = UDim2.fromOffset(-32000,0)
            root.BackgroundTransparency = 1
            root.ClipsDescendants = true
            local c = {root=root,opt=opt,device=device,step=step,items={},buttons={},full=function() return capped end}
            function c.add(r,kind,id,level,message,fix,edit)
                if not r.focus then return end
                local key = kind.."|"..r.key.."|"..id
                if not lookup[key] then
                    if #results>=10000 then capped=true return end
                    local row = {object=r.original,path=r.original:GetFullName(),key=key,kind=kind,
                        level=level,message=message,fix=fix,edit=edit,sizes={}}
                    lookup[key] = row
                    table.insert(results,row)
                end
                table.insert(lookup[key].sizes,device.name)
            end
            local function map(src,dst,screen,focus,shown,key)
                step()
                focus = focus or table.find(selected,src) ~= nil
                if src:IsA("GuiObject") then
                    shown = shown and src.Visible and not (src:IsA("CanvasGroup") and src.GroupTransparency>=1)
                    if shown then
                        table.insert(c.items,{original=src,gui=dst,screen=screen,focus=focus,key=key})
                    end
                end
                local copies = dst:GetChildren()
                local n,counts = 0,{}
                for _,child in ipairs(src:GetChildren()) do
                    step()
                    if child.Archivable then
                        n += 1
                        local copy = copies[n]
                        assert(copy and copy.Name==child.Name and copy.ClassName==child.ClassName,"UI changed during clone. Retry.")
                        local name = child.ClassName..":"..child.Name
                        counts[name] = (counts[name] or 0)+1
                        if child:IsA("LuaSourceContainer") or child:IsA("LayerCollector") or child:IsA("Sound") or child:IsA("AudioPlayer") then
                            copy:Destroy()
                        else
                            if copy:IsA("VideoFrame") then copy.Playing=false end
                            map(child,copy,screen,focus,shown,key.."/"..#name..name.."#"..counts[name])
                        end
                    else
                        skipped += 1
                    end
                end
            end
            root.Parent = host
            for _,screen in ipairs(screens) do
                local clone = screen:Clone()
                if clone then
                    local path = screen:GetFullName()
                    local ordinal=1
                    if screen.Parent then
                        for _,other in ipairs(screen.Parent:GetChildren()) do
                            if other==screen then break end
                            if other:IsA("ScreenGui") and other.Name==screen.Name then ordinal+=1 end
                        end
                    end
                    map(screen,clone,screen,#selected==0,true,path.."#"..ordinal)
                    local layer = Instance.new("Frame")
                    layer.Size = UDim2.fromScale(1,1)
                    layer.BackgroundTransparency = 1
                    layer.Parent = root
                    for _,child in ipairs(clone:GetChildren()) do child.Parent = layer end
                    clone:Destroy()
                else skipped += 1 end
            end
            task.wait()
            task.wait()
            assert(alive(),"Scan cancelled")
            c.bounds = G.rect(root)
            for _,r in ipairs(c.items) do
                step()
                local o = r.gui
                local poly,scroll,uncertain = G.visible(o,root,G.rect(o))
                if G.area(poly) > .01 then
                    r.poly,r.scroll,r.uncertain = poly,scroll,uncertain
                    local p = o
                    r.scale = 1
                    while p ~= root do
                        local scale = p:FindFirstChildOfClass("UIScale")
                        if scale then r.scale *= scale.Scale end
                        p = p.Parent
                    end
                    if r.focus and G.area(G.clip(poly,c.bounds))>.01 then overflow(c,r) end
                    if r.focus then offscreen(c,r) end
                    if o:IsA("GuiButton") and o.Interactable and o.Active then
                        table.insert(c.buttons,r)
                        touch(c,r)
                    end
                end
            end
            overlap(c)
            style(c)
            root:Destroy()
        end
    end)
    if cleanup then cleanup:Disconnect() end
    host:Destroy()
    if not ok then error(err,0) end
    return results,skipped,capped
end
return S
