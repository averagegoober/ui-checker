local G = {}
function G.box(center, size, rotation)
    local a = math.rad(rotation)
    local x = Vector2.new(math.cos(a), math.sin(a)) * size.X/2
    local y = Vector2.new(-math.sin(a), math.cos(a)) * size.Y/2
    return {center-x-y, center+x-y, center+x+y, center-x+y}
end

function G.rect(o)
    return G.box(o.AbsolutePosition + o.AbsoluteSize/2, o.AbsoluteSize, o.AbsoluteRotation)
end

-- Clip one convex polygon against another, keeping the inside of each edge.
function G.clip(poly, mask)
    for i, a in ipairs(mask) do
        if #poly == 0 then break end
        local edge = mask[i % #mask + 1] - a
        local prev = poly[#poly]
        local d = edge:Cross(prev-a)
        local out = {}
        for _, p in ipairs(poly) do
            local e = edge:Cross(p-a)
            if (e >= 0) ~= (d >= 0) then
                table.insert(out, prev + (p-prev)*(d/(d-e)))
            end
            if e >= 0 then table.insert(out,p) end
            prev,d = p,e
        end
        poly = out
    end
    return poly
end

function G.area(poly)
    local area = 0
    for i=2,#poly-1 do
        area += (poly[i]-poly[1]):Cross(poly[i+1]-poly[1])
    end
    return math.abs(area)/2
end

function G.visible(o, root, poly)
    local p = o.Parent
    local scroll, uncertain = false,false
    while p and p ~= root do
        if p:IsA("GuiObject") and p.ClipsDescendants then
            if p.AbsoluteRotation%360 ~= 0 or o.AbsoluteRotation%360 ~= 0 then
                uncertain = true
            else
                if p.AbsoluteSize.X <= 0 or p.AbsoluteSize.Y <= 0 then return {},true,true end
                poly = G.clip(poly,G.rect(p))
            end
            scroll = scroll or p:IsA("ScrollingFrame")
        end
        p = p.Parent
    end
    return poly,scroll,uncertain
end
return G
