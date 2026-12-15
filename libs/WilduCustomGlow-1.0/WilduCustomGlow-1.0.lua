--[[
This library contains work of Hendrick "nevcairiel" Leppkes
https://www.wowace.com/projects/libbuttonglow-1-0
]]

--[[
This is fork of LibCustomGlow
MIT License

Copyright (c) 2022 Benjamin Staneck

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]

-- Skom's Plate Buffs copy: renamed so it never mixes with other addons' copies, and a glow only
-- builds the parts its own style uses (one per aura icon, so the full set cost seconds on busy plates).
local MAJOR_VERSION = "SkomGlow-1.0" -- fork of WilduCustomGlow-1.0 (fork of LibCustomGlow-1.0)
local MINOR_VERSION = 31
if not LibStub then
    error(MAJOR_VERSION .. " requires LibStub.")
end
local lib = LibStub:NewLibrary(MAJOR_VERSION, MINOR_VERSION)
if not lib then
    return
end

-- Native Glow: AnimationGroups only, no OnUpdate.
--
-- options.width/height are required: the icon size the glow wraps.
-- options.shape (optional) for shaped icon skins:
--   key            shape id, part of the signature
--   vertices       closed outline, 0..1 from the top-left corner
--   round          outline is the ellipse filling the path rect
--   pathScaleX/Y   pixel/autocast path size relative to width/height
--   procTexture    static proc art, pulsed instead of the flipbook
--   ants           { texture, texCoords, frameWidth, frameHeight, scale }
--   slotTexture    static slot art, sized by slotScale
local NATIVE_GLOW_PROC_ATLAS = "UI-HUD-ActionBar-Proc-Loop-Flipbook"
local NATIVE_GLOW_PROC_SCALE = 1.4
local NATIVE_GLOW_SHAPE_PROC_TEX_COORDS = { 0.0078125, 0.5078125, 0.27734375, 0.52734375 }
local NATIVE_GLOW_SHAPE_PROC_PULSE_SCALE = 1.06
local NATIVE_GLOW_SHAPE_PROC_PULSE_DURATION = 0.5
local NATIVE_GLOW_ANTS_ATLAS = "RotationHelper_Ants_Flipbook_2x"
local NATIVE_GLOW_ANTS_SCALE = 1.5
local NATIVE_GLOW_ANTS_MAX_LAYERS = 4
local NATIVE_GLOW_AUTOCAST_TEXTURE = "Interface\\Artifacts\\Artifacts"
local NATIVE_GLOW_AUTOCAST_TEX_COORDS = { 0.8115234375, 0.9169921875, 0.8798828125, 0.9853515625 }
local NATIVE_GLOW_AUTOCAST_MAX_DENSITY = 16
local NATIVE_GLOW_AUTOCAST_SIZES = { 7, 6, 5, 4 }
local NATIVE_GLOW_SLOT_ATLAS = "newplayertutorial-drag-slotblue"
local NATIVE_GLOW_SLOT_SCALE = 1.9
local NATIVE_GLOW_WHITE = "Interface\\Buttons\\WHITE8X8"
local NATIVE_GLOW_PIXEL_HORIZONTAL = "Interface\\AddOns\\SkomsPlateBuffs\\media\\glow_dash_h.tga"
local NATIVE_GLOW_PIXEL_VERTICAL = "Interface\\AddOns\\SkomsPlateBuffs\\media\\glow_dash_v.tga"
local NATIVE_GLOW_PIXEL_MAX_DENSITY = 16
local NATIVE_GLOW_RECT_VERTICES = { { x = 0, y = 1 }, { x = 0, y = 0 }, { x = 1, y = 0 }, { x = 1, y = 1 } }
local NATIVE_GLOW_ELLIPSE_SIDES = 24
local NATIVE_GLOW_SNAP_DURATION = 0.001
local NATIVE_GLOW_FRAME_LEVEL = 8
local nativeGlowDriverQueue = setmetatable({}, { __mode = "k" })
local nativeGlowDriverFrame

local NATIVE_GLOW_ELLIPSE_VERTICES = {}
for index = 1, NATIVE_GLOW_ELLIPSE_SIDES do
    local angle = math.rad(90 - ((index - 1) * 360 / NATIVE_GLOW_ELLIPSE_SIDES))
    NATIVE_GLOW_ELLIPSE_VERTICES[index] = { x = 0.5 + (0.5 * math.cos(angle)), y = 0.5 - (0.5 * math.sin(angle)) }
end

local function SyncNativeGlowVisibilityDriver(glow, combatOnly)
    glow.nativeGlowCombatOnly = combatOnly == true
    if InCombatLockdown() then
        glow.nativeGlowDriverPending = true
        nativeGlowDriverQueue[glow] = true
        if not nativeGlowDriverFrame then
            nativeGlowDriverFrame = CreateFrame("Frame")
            nativeGlowDriverFrame:SetScript("OnEvent", function(self)
                if InCombatLockdown() then
                    return
                end
                self:UnregisterEvent("PLAYER_REGEN_ENABLED")
                for queuedGlow in pairs(nativeGlowDriverQueue) do
                    nativeGlowDriverQueue[queuedGlow] = nil
                    if queuedGlow.nativeGlowDriverPending then
                        SyncNativeGlowVisibilityDriver(queuedGlow, queuedGlow.nativeGlowCombatOnly)
                    end
                end
            end)
        end
        nativeGlowDriverFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end

    if UnregisterStateDriver then
        UnregisterStateDriver(glow, "visibility")
    end
    if glow.nativeGlowCombatOnly and RegisterStateDriver then
        RegisterStateDriver(glow, "visibility", "[combat] show; hide")
    end
    glow.nativeGlowDriverPending = nil
end

local function CreateNativeFlipBook(parent, atlas)
    local texture = parent:CreateTexture(nil, "OVERLAY", nil, 7)
    texture:SetPoint("CENTER")
    texture:SetBlendMode("ADD")
    texture:SetAtlas(atlas, false)

    local animation = texture:CreateAnimationGroup()
    animation:SetLooping("REPEAT")
    local flipBook = animation:CreateAnimation("FlipBook")
    flipBook:SetFlipBookRows(6)
    flipBook:SetFlipBookColumns(5)
    flipBook:SetFlipBookFrames(30)
    flipBook:SetFlipBookFrameWidth(0)
    flipBook:SetFlipBookFrameHeight(0)
    return texture, animation, flipBook
end

local function IsNativeShapedPath(shape)
    return shape ~= nil and (shape.vertices ~= nil or shape.round == true)
end

-- Round shapes are a 24-gon: one path type fits every aspect ratio.
local function GetNativePathVertices(shape)
    if shape and shape.round then
        return NATIVE_GLOW_ELLIPSE_VERTICES
    end
    return shape and shape.vertices or NATIVE_GLOW_RECT_VERTICES
end

-- Density <= 0 picks the style default. Negative frequency runs counter-clockwise.
local function GetNativeCount(density, default)
    local count = math.floor((tonumber(density) or 0) + 0.5)
    return count > 0 and count or default
end

local function GetNativeMotion(frequency, defaultPeriod)
    local configured = tonumber(frequency) or 0
    local direction = configured < 0 and -1 or 1
    local period = configured ~= 0 and math.abs(1 / configured) or defaultPeriod
    return direction, period
end

local function GetNativePathSize(width, height, shape)
    return width * (shape and shape.pathScaleX or 1), height * (shape and shape.pathScaleY or 1)
end

-- Clockwise edges from the bottom-left corner: positive frequency runs clockwise.
local function BuildNativePath(vertices, width, height)
    local count = #vertices
    local points = {}
    for index, vertex in ipairs(vertices) do
        points[index] = { x = vertex.x * width, y = (1 - vertex.y) * height }
    end
    local area = 0
    for index, point in ipairs(points) do
        local nextPoint = points[(index % count) + 1]
        area = area + (point.x * nextPoint.y) - (nextPoint.x * point.y)
    end
    if area > 0 then
        for index = 1, math.floor(count / 2) do
            points[index], points[count - index + 1] = points[count - index + 1], points[index]
        end
    end

    local edges = {}
    local total = 0
    for index, point in ipairs(points) do
        local nextPoint = points[(index % count) + 1]
        local dx, dy = nextPoint.x - point.x, nextPoint.y - point.y
        local length = math.sqrt((dx * dx) + (dy * dy))
        edges[index] = { x = point.x, y = point.y, dx = dx, dy = dy, length = length, start = total, angle = math.atan2(dy, dx) }
        total = total + length
    end
    return edges, total
end

-- One lap of waypoints from startPosition back to it, each with its edge heading.
local function BuildNativeRoute(edges, total, startPosition, direction)
    local count = #edges
    startPosition = startPosition % total
    local startIndex = count
    for index, edge in ipairs(edges) do
        if startPosition < edge.start + edge.length then
            startIndex = index
            break
        end
    end
    local startEdge = edges[startIndex]
    local fraction = startEdge.length > 0 and (startPosition - startEdge.start) / startEdge.length or 0
    local startX, startY = startEdge.x + (startEdge.dx * fraction), startEdge.y + (startEdge.dy * fraction)

    local route = {}
    for step = 1, count + 1 do
        local edgeIndex
        if direction > 0 then
            edgeIndex = ((startIndex + step - 2) % count) + 1
        else
            edgeIndex = ((startIndex - step) % count) + 1
        end
        local edge = edges[edgeIndex]
        local x, y
        if step > count then
            x, y = startX, startY
        elseif direction > 0 then
            x, y = edge.x + edge.dx, edge.y + edge.dy
        else
            x, y = edge.x, edge.y
        end
        route[step] = { x = x, y = y, angle = direction > 0 and edge.angle or edge.angle + math.pi }
    end
    return startX, startY, route
end

local function NormalizeNativeTurn(radians)
    radians = radians % (2 * math.pi)
    if radians > math.pi then
        radians = radians - (2 * math.pi)
    end
    return radians
end

local function EnsureNativePathAnimation(item, region, steps, rotates)
    local path = item.path
    if not path then
        path = { group = region:CreateAnimationGroup(), translations = {}, rotations = {} }
        path.group:SetLooping("REPEAT")
        item.path = path
    end
    for step = #path.translations + 1, steps do
        local translation = path.group:CreateAnimation("Translation")
        translation:SetSmoothing("NONE")
        path.translations[step] = translation
    end
    if rotates then
        for step = #path.rotations + 1, steps do
            local rotation = path.group:CreateAnimation("Rotation")
            rotation:SetSmoothing("NONE")
            rotation:SetOrigin("CENTER", 0, 0)
            path.rotations[step] = rotation
        end
    end
    return path
end

local function StopNativeMotion(item)
    if item.path then
        item.path.group:Stop()
    end
end

-- Moves region along route in period seconds. Rotating regions snap to each
-- edge heading at the corners.
local function PlayNativeRoute(item, region, startX, startY, route, total, period, rotates)
    local steps = #route
    local path = EnsureNativePathAnimation(item, region, steps, rotates)
    local previousX, previousY = startX, startY
    for step, translation in ipairs(path.translations) do
        local waypoint = route[step]
        if waypoint then
            local offsetX, offsetY = waypoint.x - previousX, waypoint.y - previousY
            local length = math.sqrt((offsetX * offsetX) + (offsetY * offsetY))
            translation:SetOrder(step)
            translation:SetOffset(offsetX, offsetY)
            translation:SetDuration(math.max(NATIVE_GLOW_SNAP_DURATION, (length / total) * period))
            previousX, previousY = waypoint.x, waypoint.y
        else
            translation:SetOrder(steps)
            translation:SetOffset(0, 0)
            translation:SetDuration(0)
        end
    end
    if rotates then
        for step, rotation in ipairs(path.rotations) do
            local waypoint = route[step]
            local previous = route[step - 1]
            rotation:SetOrder(math.min(step, steps))
            if waypoint and previous then
                rotation:SetDegrees(math.deg(NormalizeNativeTurn(waypoint.angle - previous.angle)))
                rotation:SetDuration(NATIVE_GLOW_SNAP_DURATION)
            else
                rotation:SetDegrees(0)
                rotation:SetDuration(0)
            end
        end
    end
    path.group:Play()
end

local function EnsureNativePixelBar(pixel, index)
    local bar = pixel.bars[index]
    if not bar then
        local texture = pixel:CreateTexture(nil, "OVERLAY", nil, 7)
        texture:SetTexture(NATIVE_GLOW_WHITE)
        texture:Hide()
        bar = { texture = texture }
        pixel.bars[index] = bar
    end
    return bar
end

local function EnsureNativeProcPulse(glow)
    if not glow.procPulse then
        glow.procPulse = glow.procLoop:CreateAnimationGroup()
        glow.procPulse:SetLooping("BOUNCE")
        glow.procPulseScale = glow.procPulse:CreateAnimation("Scale")
        glow.procPulseScale:SetOrigin("CENTER", 0, 0)
        glow.procPulseScale:SetScaleTo(NATIVE_GLOW_SHAPE_PROC_PULSE_SCALE, NATIVE_GLOW_SHAPE_PROC_PULSE_SCALE)
    end
    return glow.procPulse
end

-- Prebuilds everything a shape needs: restricted AuraButton glows can't create
-- regions or animations after their initializer.
local function ReserveNativeShape(glow, shape)
    local steps = #GetNativePathVertices(shape) + 1
    for _, item in ipairs(glow.autoCastItems) do
        EnsureNativePathAnimation(item, item.texture, steps, false)
    end
    if IsNativeShapedPath(shape) then
        for index = 1, NATIVE_GLOW_PIXEL_MAX_DENSITY do
            local bar = EnsureNativePixelBar(glow.pixel, index)
            EnsureNativePathAnimation(bar, bar.texture, steps, true)
        end
    end
    if shape and shape.procTexture then
        EnsureNativeProcPulse(glow)
    end
end

function lib.NativeGlow_Create(parent, template, shape, style)
    local glow = CreateFrame("Frame", nil, parent, template)
    glow:EnableMouse(false)

    local procLoop, procAnimation, procFlipBook = CreateNativeFlipBook(glow, NATIVE_GLOW_PROC_ATLAS)
    procLoop:SetBlendMode("BLEND")
    glow.procLoop = procLoop
    glow.procAnimation = procAnimation
    glow.procFlipBook = procFlipBook

    glow.autoCastItems = {}
    -- default density only (4 a layer): callers here never ask for more
    for layer = 1, style == "AUTOCAST" and #NATIVE_GLOW_AUTOCAST_SIZES or 0 do
        for sparkle = 1, 4 do
            local texture = glow:CreateTexture(nil, "OVERLAY", nil, 7)
            texture:SetTexture(NATIVE_GLOW_AUTOCAST_TEXTURE)
            texture:SetTexCoord(unpack(NATIVE_GLOW_AUTOCAST_TEX_COORDS))
            texture:SetBlendMode("ADD")
            texture:SetDesaturated(true)
            texture:Hide()
            glow.autoCastItems[#glow.autoCastItems + 1] = {
                texture = texture,
                layer = layer,
                sparkle = sparkle,
            }
        end
    end

    glow.antsLayers = {}
    for layer = 1, style == "ANTS" and NATIVE_GLOW_ANTS_MAX_LAYERS or 0 do
        local texture, animation, flipBook = CreateNativeFlipBook(glow, NATIVE_GLOW_ANTS_ATLAS)
        texture:SetBlendMode("BLEND")
        texture:SetDesaturated(true)
        texture:Hide()
        glow.antsLayers[layer] = { texture = texture, animation = animation, flipBook = flipBook }
    end

    local pixel = CreateFrame("Frame", nil, glow)
    pixel:SetAllPoints()
    pixel.edges = {}
    -- the moving edges only for the pixel style (16 objects a glow otherwise unused)
    for edgeIndex = 1, style == "PIXEL" and 4 or 0 do
        local edge = {}
        edge.mask = pixel:CreateMaskTexture()
        edge.mask:SetTexture(NATIVE_GLOW_WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        edge.strip = pixel:CreateTexture(nil, "OVERLAY", nil, 7)
        edge.strip:AddMaskTexture(edge.mask)
        edge.strip:SetBlendMode("ADD")
        edge.animation = edge.strip:CreateAnimationGroup()
        edge.animation:SetLooping("REPEAT")
        edge.translation = edge.animation:CreateAnimation("Translation")
        edge.translation:SetSmoothing("NONE")
        pixel.edges[edgeIndex] = edge
    end
    pixel.bars = {}
    glow.pixel = pixel

    local slot = glow:CreateTexture(nil, "OVERLAY", nil, 7)
    slot:SetAllPoints()
    slot:SetAtlas(NATIVE_GLOW_SLOT_ATLAS, false)
    slot:SetBlendMode("ADD")
    glow.slot = slot

    ReserveNativeShape(glow, shape)
    return glow
end

local function ConfigureNativePixelGlow(pixel, width, height, color, frequency, density, thickness, restart)
    local shouldRestart = restart ~= false
    local count = GetNativeCount(density, 8)
    local direction, period = GetNativeMotion(frequency, 4)
    local perimeter = 2 * (width + height)
    local cycle = perimeter / count
    local animationDuration = math.max(0.01, period / count)
    local edges = {
        { texture = NATIVE_GLOW_PIXEL_HORIZONTAL, length = width, dx = cycle * direction, dy = 0, base = 0 },
        { texture = NATIVE_GLOW_PIXEL_VERTICAL, length = height, dx = 0, dy = -cycle * direction, base = width / cycle },
        { texture = NATIVE_GLOW_PIXEL_HORIZONTAL, length = width, dx = -cycle * direction, dy = 0, base = (width + height) / cycle },
        { texture = NATIVE_GLOW_PIXEL_VERTICAL, length = height, dx = 0, dy = cycle * direction, base = ((width * 2) + height) / cycle },
    }

    for edgeIndex, edgeOptions in ipairs(edges) do
        local edge = pixel.edges[edgeIndex]
        if shouldRestart then
            edge.animation:Stop()
        end
        edge.mask:ClearAllPoints()
        edge.strip:ClearAllPoints()
        edge.strip:SetTexture(edgeOptions.texture, "REPEAT", "REPEAT")
        edge.strip:SetVertexColor(color[1], color[2], color[3], color[4])
        local textureCycles = (edgeOptions.length + cycle) / cycle
        if edgeIndex == 1 then
            edge.mask:SetSize(edgeOptions.length, thickness)
            edge.mask:SetPoint("TOPLEFT", pixel, "TOPLEFT")
            edge.strip:SetSize(edgeOptions.length + cycle, thickness)
            edge.strip:SetPoint("TOPLEFT", pixel, "TOPLEFT", edgeOptions.dx > 0 and -cycle or 0, 0)
            edge.strip:SetTexCoord(edgeOptions.base, edgeOptions.base + textureCycles, 0, 1)
        elseif edgeIndex == 2 then
            edge.mask:SetSize(thickness, edgeOptions.length)
            edge.mask:SetPoint("TOPRIGHT", pixel, "TOPRIGHT")
            edge.strip:SetSize(thickness, edgeOptions.length + cycle)
            local point = edgeOptions.dy < 0 and "TOPRIGHT" or "BOTTOMRIGHT"
            edge.strip:SetPoint(point, pixel, point, 0, edgeOptions.dy < 0 and cycle or -cycle)
            edge.strip:SetTexCoord(0, 1, edgeOptions.base, edgeOptions.base + textureCycles)
        elseif edgeIndex == 3 then
            edge.mask:SetSize(edgeOptions.length, thickness)
            edge.mask:SetPoint("BOTTOMLEFT", pixel, "BOTTOMLEFT")
            edge.strip:SetSize(edgeOptions.length + cycle, thickness)
            edge.strip:SetPoint("BOTTOMLEFT", pixel, "BOTTOMLEFT", edgeOptions.dx > 0 and -cycle or 0, 0)
            edge.strip:SetTexCoord(edgeOptions.base, edgeOptions.base + textureCycles, 0, 1)
        else
            edge.mask:SetSize(thickness, edgeOptions.length)
            edge.mask:SetPoint("BOTTOMLEFT", pixel, "BOTTOMLEFT")
            edge.strip:SetSize(thickness, edgeOptions.length + cycle)
            local point = edgeOptions.dy < 0 and "TOPLEFT" or "BOTTOMLEFT"
            edge.strip:SetPoint(point, pixel, point, 0, edgeOptions.dy < 0 and cycle or -cycle)
            edge.strip:SetTexCoord(0, 1, edgeOptions.base, edgeOptions.base + textureCycles)
        end
        edge.translation:SetOffset(edgeOptions.dx, edgeOptions.dy)
        edge.translation:SetDuration(animationDuration)
        edge.mask:Show()
        edge.strip:Show()
        if shouldRestart or not edge.animation:IsPlaying() then
            edge.animation:Play()
        end
    end
end

local function StopNativePixelGlow(pixel)
    for _, edge in ipairs(pixel.edges) do
        edge.animation:Stop()
        edge.strip:Hide()
    end
end

local function StopNativePixelBars(pixel)
    for _, bar in ipairs(pixel.bars) do
        StopNativeMotion(bar)
        bar.texture:Hide()
    end
end

-- Shaped outlines: each dash is a bar that travels the outline and turns at
-- its corners.
local function ConfigureNativeShapedPixelGlow(pixel, width, height, shape, color, frequency, density, thickness)
    local count = GetNativeCount(density, 8)
    local direction, period = GetNativeMotion(frequency, 4)
    local length = math.max(2, math.floor(math.min(width, height) * 0.2))
    local edges, total = BuildNativePath(GetNativePathVertices(shape), width, height)

    for index = 1, count do
        local bar = EnsureNativePixelBar(pixel, index)
        local texture = bar.texture
        StopNativeMotion(bar)
        texture:SetVertexColor(color[1], color[2], color[3], color[4])
        texture:SetSize(length, thickness)
        texture:ClearAllPoints()
        local startX, startY, route = BuildNativeRoute(edges, total, ((index - 1) / count) * total, direction)
        texture:SetRotation(route[1].angle)
        texture:SetPoint("CENTER", pixel, "BOTTOMLEFT", startX, startY)
        PlayNativeRoute(bar, texture, startX, startY, route, total, period, true)
        texture:Show()
    end
    for index = count + 1, #pixel.bars do
        local bar = pixel.bars[index]
        StopNativeMotion(bar)
        bar.texture:Hide()
    end
end

local function ConfigureNativeAutoCastGlow(glow, width, height, shape, color, frequency, density, scale)
    local count = math.min(NATIVE_GLOW_AUTOCAST_MAX_DENSITY, GetNativeCount(density, 4))
    local direction, period = GetNativeMotion(frequency, 8)
    local sparkleScale = math.max(0.5, math.min(5, tonumber(scale) or 1))
    local edges, total = BuildNativePath(GetNativePathVertices(shape), width, height)

    for _, item in ipairs(glow.autoCastItems) do
        StopNativeMotion(item)
        if item.sparkle <= count then
            local texture = item.texture
            local size = NATIVE_GLOW_AUTOCAST_SIZES[item.layer] * sparkleScale
            texture:SetSize(size, size)
            texture:SetVertexColor(color[1], color[2], color[3], color[4])
            texture:ClearAllPoints()
            local startX, startY, route = BuildNativeRoute(edges, total, (item.sparkle / count) * total, direction)
            texture:SetPoint("CENTER", glow, "BOTTOMLEFT", startX, startY)
            PlayNativeRoute(item, texture, startX, startY, route, total, period * item.layer, false)
            texture:Show()
        else
            item.texture:Hide()
        end
    end
end

local function StopNativeAutoCastGlow(glow)
    for _, item in ipairs(glow.autoCastItems) do
        StopNativeMotion(item)
        item.texture:Hide()
    end
end

local function SetNativeAnimationPlaying(animation, playing)
    if playing then
        if not animation:IsPlaying() then
            animation:Play()
        end
    elseif animation:IsPlaying() then
        animation:Stop()
    end
end

local function SetNativeGlowVisualShown(texture, animation, shown)
    texture:SetShown(shown)
    SetNativeAnimationPlaying(animation, shown)
end

local function ApplyNativeProcArt(glow, shape)
    local texture = shape and shape.procTexture
    if texture then
        glow.procLoop:SetTexture(texture)
        glow.procLoop:SetTexCoord(unpack(NATIVE_GLOW_SHAPE_PROC_TEX_COORDS))
        glow.procLoop:SetBlendMode("ADD")
    else
        glow.procLoop:SetAtlas(NATIVE_GLOW_PROC_ATLAS, false)
        glow.procLoop:SetBlendMode("BLEND")
    end
    return texture ~= nil
end

local function ApplyNativeAntsArt(layer, shape)
    local ants = shape and shape.ants
    if ants then
        layer.texture:SetTexture(ants.texture)
        layer.texture:SetTexCoord(unpack(ants.texCoords))
        layer.flipBook:SetFlipBookFrameWidth(ants.frameWidth)
        layer.flipBook:SetFlipBookFrameHeight(ants.frameHeight)
    else
        layer.texture:SetAtlas(NATIVE_GLOW_ANTS_ATLAS, false)
        layer.flipBook:SetFlipBookFrameWidth(0)
        layer.flipBook:SetFlipBookFrameHeight(0)
    end
end

local function GetNativeAntsLayerCount(layers)
    return math.max(1, math.min(NATIVE_GLOW_ANTS_MAX_LAYERS, math.floor(tonumber(layers) or 1)))
end

local function StopNativeAnts(glow)
    for _, layer in ipairs(glow.antsLayers) do
        SetNativeGlowVisualShown(layer.texture, layer.animation, false)
    end
end

local function ApplyNativeSlotArt(glow, shape)
    if shape and shape.slotTexture then
        glow.slot:SetTexture(shape.slotTexture)
        glow.slot:SetTexCoord(0, 1, 0, 1)
    else
        glow.slot:SetAtlas(NATIVE_GLOW_SLOT_ATLAS, false)
    end
end

function lib.NativeGlow_GetSignature(options)
    options = options or {}
    local color = options.color or {}
    return string.format(
        "%s:%.4f:%.4f:%.4f:%.4f:%.4f:%.4f:%.4f:%.4f:%.4f:%.4f:%s",
        options.style or "PROC",
        color[1] or -1,
        color[2] or -1,
        color[3] or -1,
        color[4] or -1,
        tonumber(options.duration) or 1,
        tonumber(options.frequency) or 0,
        tonumber(options.density) or 0,
        tonumber(options.autoCastScale) or 1,
        tonumber(options.pixelSize) or 1,
        tonumber(options.width) or 0,
        tostring(options.combatOnly == true)
    )
        .. ":"
        .. tostring(options.height or 0)
        .. ":"
        .. GetNativeAntsLayerCount(options.antsLayers)
        .. ":"
        .. (options.shape and options.shape.key or "")
end

function lib.NativeGlow_SetVisible(glow, visible)
    if not glow then
        return nil
    end
    if visible then
        glow:Show()
    end
    glow:SetAlpha(visible and 1 or 0)
    return glow
end

-- Returns width, height and whether anything changed.
local function LayoutNativeGlow(glow, options)
    local anchor = options.anchor or glow.nativeGlowAnchor or glow:GetParent()
    local width = math.max(1, options.width)
    local height = math.max(1, options.height)
    local style = options.style
    local shape = options.shape
    local shapeKey = shape and shape.key or ""
    local levelParent = options.frameLevelParent or glow.nativeGlowFrameLevelParent or anchor
    local offsetX, offsetY = options.offsetX or 0, options.offsetY or 0
    local layoutChanged = glow.nativeGlowAnchor ~= anchor
        or glow.nativeGlowOffsetX ~= offsetX
        or glow.nativeGlowOffsetY ~= offsetY
        or glow.nativeGlowStyle ~= style
        or glow.nativeGlowFrameLevelParent ~= levelParent
        or glow.nativeGlowWidth ~= width
        or glow.nativeGlowHeight ~= height
        or glow.nativeGlowShapeKey ~= shapeKey

    if not layoutChanged then
        return width, height, false
    end

    glow.nativeGlowAnchor = anchor
    glow.nativeGlowOffsetX = offsetX
    glow.nativeGlowOffsetY = offsetY
    glow.nativeGlowStyle = style
    glow.nativeGlowFrameLevelParent = levelParent
    glow.nativeGlowWidth = width
    glow.nativeGlowHeight = height
    glow.nativeGlowShapeKey = shapeKey

    glow:ClearAllPoints()
    if style == "DEFAULT" or style == "PROC" then
        glow:SetSize(width * NATIVE_GLOW_PROC_SCALE, height * NATIVE_GLOW_PROC_SCALE)
    elseif style == "ANTS" then
        local scale = shape and shape.ants and shape.ants.scale or NATIVE_GLOW_ANTS_SCALE
        glow:SetSize(width * scale, height * scale)
    elseif style == "PIXEL" or style == "AUTOCAST" then
        glow:SetSize(GetNativePathSize(width, height, shape))
    else
        glow:SetSize(width, height)
    end
    glow:SetPoint("CENTER", anchor, "CENTER", offsetX, offsetY)
    glow:SetFrameLevel(levelParent:GetFrameLevel() + NATIVE_GLOW_FRAME_LEVEL)

    glow.procLoop:ClearAllPoints()
    glow.procLoop:SetAllPoints(glow)
    for _, layer in ipairs(glow.antsLayers) do
        layer.texture:ClearAllPoints()
        layer.texture:SetAllPoints(glow)
    end
    glow.pixel:ClearAllPoints()
    glow.pixel:SetAllPoints(glow)
    local slotScale = shape and shape.slotTexture and shape.slotScale or NATIVE_GLOW_SLOT_SCALE
    glow.slot:ClearAllPoints()
    glow.slot:SetPoint("CENTER", glow, "CENTER")
    glow.slot:SetSize(width * slotScale, height * slotScale)
    return width, height, true
end

local function ConfigureNativePath(glow, style, width, height, shape, color, frequency, density, pixelSize, autoCastScale, restart)
    local pathWidth, pathHeight = GetNativePathSize(width, height, shape)
    local thickness = math.max(1, tonumber(pixelSize) or 1)
    if style == "PIXEL" and IsNativeShapedPath(shape) then
        StopNativePixelGlow(glow.pixel)
        ConfigureNativeShapedPixelGlow(glow.pixel, pathWidth, pathHeight, shape, color, frequency, density, thickness)
    elseif style == "PIXEL" then
        StopNativePixelBars(glow.pixel)
        ConfigureNativePixelGlow(glow.pixel, pathWidth, pathHeight, color, frequency, density, thickness, restart)
    else
        StopNativePixelGlow(glow.pixel)
        StopNativePixelBars(glow.pixel)
    end
    if style == "AUTOCAST" then
        ConfigureNativeAutoCastGlow(glow, pathWidth, pathHeight, shape, color, frequency, density, autoCastScale)
    else
        StopNativeAutoCastGlow(glow)
    end
end

function lib.NativeGlow_Configure(glow, options, frameLevelParent)
    local anchor = options.anchor or glow:GetParent()
    local width = math.max(1, options.width)
    local height = math.max(1, options.height)
    local style = options.style or "PROC"
    local shape = options.shape
    local hasCustomColor = type(options.color) == "table"
    local usesGoldDefault = style == "PIXEL" or style == "AUTOCAST"
    local color = hasCustomColor and options.color or usesGoldDefault and { 1, 210 / 255, 0, 1 } or { 1, 1, 1, 1 }
    local r, g, b, a = color[1] or 1, color[2] or 1, color[3] or 1, color[4] or 1
    local enabled = options.enabled ~= false
    local duration = math.max(0.05, tonumber(options.duration) or 1)

    glow.nativeGlowOptions = {
        style = style,
        color = { r, g, b, a },
        frequency = options.frequency,
        density = options.density,
        autoCastScale = options.autoCastScale,
        pixelSize = options.pixelSize,
        shape = shape,
    }
    LayoutNativeGlow(glow, {
        anchor = anchor,
        width = width,
        height = height,
        style = style,
        shape = shape,
        frameLevelParent = frameLevelParent or anchor,
    })

    glow:Show()
    SyncNativeGlowVisibilityDriver(glow, options.combatOnly)
    lib.NativeGlow_SetVisible(glow, enabled)

    glow.procAnimation:Stop()
    StopNativeAnts(glow)
    if glow.procPulse then
        glow.procPulse:Stop()
    end
    local shapedProc = ApplyNativeProcArt(glow, shape)
    ApplyNativeSlotArt(glow, shape)
    glow.procLoop:SetDesaturated(hasCustomColor)
    glow.slot:SetDesaturated(hasCustomColor)
    glow.procLoop:SetVertexColor(r, g, b, a)
    glow.slot:SetVertexColor(r, g, b, a)

    ConfigureNativePath(glow, style, width, height, shape, color, options.frequency, options.density, options.pixelSize, options.autoCastScale, true)

    glow.procFlipBook:SetDuration(duration)

    local showProc = style == "DEFAULT" or style == "PROC"
    glow.procLoop:SetShown(showProc)
    SetNativeAnimationPlaying(glow.procAnimation, showProc and not shapedProc)
    if shapedProc then
        local pulse = EnsureNativeProcPulse(glow)
        glow.procPulseScale:SetDuration(NATIVE_GLOW_SHAPE_PROC_PULSE_DURATION * duration)
        SetNativeAnimationPlaying(pulse, showProc)
    end
    local antsLayerCount = style == "ANTS" and GetNativeAntsLayerCount(options.antsLayers) or 0
    for index, layer in ipairs(glow.antsLayers) do
        ApplyNativeAntsArt(layer, shape)
        layer.texture:SetVertexColor(r, g, b, a)
        layer.flipBook:SetDuration(duration)
        SetNativeGlowVisualShown(layer.texture, layer.animation, index <= antsLayerCount)
    end
    glow.pixel:SetShown(style == "PIXEL")
    glow.slot:SetShown(style == "SLOT")
    glow.nativeGlowSignature = lib.NativeGlow_GetSignature(options)
    return glow
end

-- Moves or resizes a configured glow. options: width, height, and optionally
-- anchor, offsetX/Y, frameLevelParent.
function lib.NativeGlow_Layout(glow, options)
    local cached = glow.nativeGlowOptions
    local style = cached.style
    local width, height, layoutChanged = LayoutNativeGlow(glow, {
        anchor = options.anchor,
        offsetX = options.offsetX,
        offsetY = options.offsetY,
        width = options.width,
        height = options.height,
        style = style,
        shape = cached.shape,
        frameLevelParent = options.frameLevelParent,
    })
    if layoutChanged and (style == "PIXEL" or style == "AUTOCAST") then
        ConfigureNativePath(glow, style, width, height, cached.shape, cached.color, cached.frequency, cached.density, cached.pixelSize, cached.autoCastScale, false)
    end
    return glow
end

function lib.NativeGlow_Start(parent, options)
    local glow = parent._NativeGlow
    if not glow then
        glow = lib.NativeGlow_Create(parent, nil, options.shape, options.style)
        parent._NativeGlow = glow
    end
    if glow.nativeGlowSignature == lib.NativeGlow_GetSignature(options) then
        return lib.NativeGlow_SetVisible(glow, options.enabled ~= false)
    end
    return lib.NativeGlow_Configure(glow, options)
end

function lib.NativeGlow_Stop(parent)
    local glow = parent._NativeGlow
    if not glow then
        return
    end
    SyncNativeGlowVisibilityDriver(glow, false)
    StopNativePixelGlow(glow.pixel)
    StopNativePixelBars(glow.pixel)
    StopNativeAutoCastGlow(glow)
    SetNativeGlowVisualShown(glow.procLoop, glow.procAnimation, false)
    if glow.procPulse then
        glow.procPulse:Stop()
    end
    StopNativeAnts(glow)
    glow.slot:Hide()
    glow:SetAlpha(0)
    glow:Hide()
    glow.nativeGlowSignature = nil
    glow.nativeGlowOptions = nil
end
