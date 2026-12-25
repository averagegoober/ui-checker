local G = require(script.Parent.Geometry)
return function(c,r)
    local o = r.gui
    if not (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) then return end
    if o.TextTransparency >= 1 or o.ContentText == "" then return end
    local b,s = o.TextBounds,o.AbsoluteSize
    local pad = o:FindFirstChildOfClass("UIPadding")
    local function px(u,n) return u.Scale*n + u.Offset*r.scale end
    local l,t,right,bot = 0,0,0,0
    if pad then
        l,right = px(pad.PaddingLeft,s.X),px(pad.PaddingRight,s.X)
        t,bot = px(pad.PaddingTop,s.Y),px(pad.PaddingBottom,s.Y)
    end
    local room = s-Vector2.new(l+right,t+bot)
    if not o.TextFits or b.X > room.X+1 or b.Y > room.Y+1 then
        local soft = o.TextScaled or o.TextTruncate ~= Enum.TextTruncate.None or o:IsA("TextBox")
        c.add(r,"Overflow","fit",soft and "Info" or "Error",
            ("Text may overflow (%d x %d in %d x %d available)"):format(b.X,b.Y,room.X,room.Y),
            "Increase the text area or wrap into a taller box.")
    end
    if o.TextScaled then
        local constraint = o:FindFirstChildOfClass("UITextSizeConstraint")
        if b.Y+0.5 < c.opt.text or (constraint and constraint.MaxTextSize*r.scale < c.opt.text) then
            c.add(r,"Overflow","small","Info","Scaled text may be below "..c.opt.text.." px",
                "Allow more space and set a readable UITextSizeConstraint minimum.")
        end
    end
    if b.X*b.Y <= 0 then return end
    local x,y = o.TextXAlignment.Name,o.TextYAlignment.Name
    local dx = (room.X-b.X)*(x=="Left" and 0 or x=="Right" and 1 or .5)
    local dy = (room.Y-b.Y)*(y=="Top" and 0 or y=="Bottom" and 1 or .5)
    local offset = Vector2.new(l+dx,t+dy)+(b-s)/2
    local a = math.rad(o.AbsoluteRotation)
    local rotated = Vector2.new(offset.X*math.cos(a)-offset.Y*math.sin(a),offset.X*math.sin(a)+offset.Y*math.cos(a))
    local poly = G.box(o.AbsolutePosition+s/2+rotated,b,o.AbsoluteRotation)
    local visible,scroll,uncertain = G.visible(o,c.root,poly)
    if not scroll and G.area(visible)+math.max(b.X,b.Y) < b.X*b.Y then
        c.add(r,"Overflow","clip",(uncertain or o.RichText) and "Info" or "Warning",
            "An ancestor clips the text bounds","Move the text inside its clipping parent or enlarge that parent.")
    end
end
