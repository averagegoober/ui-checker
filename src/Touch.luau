local G = require(script.Parent.Geometry)
return function(c,r)
    if not c.device.touch or not r.focus then return end
    local onScreen = G.clip(r.poly,c.bounds)
    if G.area(onScreen)<1 then return end
    local s = r.gui.AbsoluteSize
    if math.min(s.X,s.Y)+.01<c.opt.touch then
        c.add(r,"Touch","small",r.uncertain and "Info" or "Warning",
            "Button has a side below "..c.opt.touch.." px",
            "Enlarge the hit area or add a UISizeConstraint and recheck spacing.")
    elseif not r.scroll and G.area(onScreen)<c.opt.touch^2 then
        c.add(r,"Touch","clipped","Info","Clipping reduces the usable touch area",
            "Keep the full hit area inside the visible region.")
    end
end
