local G = require(script.Parent.Geometry)
return function(c,r)
    if r.scroll then return end
    local area = G.area(r.poly)
    local inside = G.area(G.clip(r.poly,c.bounds))
    if area-inside<=math.max(1,math.sqrt(area)*.5) then return end
    local o = r.gui
    local full = inside<.01
    local soft = r.uncertain or not o:IsA("GuiButton")
    c.add(r,"Offscreen",full and "full" or "partial",soft and "Info" or (full and "Error" or "Warning"),
        full and "Fully outside the screen" or "Partly outside the screen",
        "Check AnchorPoint, scale, offsets and size constraints.")
end
