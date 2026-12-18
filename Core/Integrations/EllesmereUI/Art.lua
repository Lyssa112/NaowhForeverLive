-- Art.lua: Clean Window Art, the Blizzard art EllesmereUI leaves over its window color, held out of sight.
local ns = _G.NaowhForever
local E = ns.EUI

local ROOTS = { "PlayerSpellsFrame", "CollectionsJournal", "LegacySystemFrame" }
local SPELLBOOK_ROOT, SPELLBOOK_PAGE = "PlayerSpellsFrame", "SpellBookFrame"
local PAGE_ART = { "BookBGLeft", "BookBGRight", "BookBGHalved" }
local APPEARANCES_BACKDROP = 374154
local CARD_ALPHA, DISABLED_CARD_ALPHA = 1, 0.55
local FADE = {
    ["legacy-challenge-bg"] = true,
    ["legacy-tree-frame-background"] = true,
    ["collections-background-tile"] = true,
    [APPEARANCES_BACKDROP] = true,
}
local CARDS = {
    ["legacy-challenge-cards"] = CARD_ALPHA,
    ["legacy-challenge-cards-disable"] = DISABLED_CARD_ALPHA,
    ["legacy-tree-frame-card"] = CARD_ALPHA,
    ["legacy-challenge-left-sub-tab"] = CARD_ALPHA,
}
local DIVIDERS = { ["legacy-tree-frame-divider-vertical"] = true }
local FILL_ROLE, EDGE_ROLE = "bg", "border"
local HIDDEN, OPAQUE = 0, 1
local EDGE_SIZE, MIN_PIXELS = 1, 1
local CARD_LAYER, CARD_LEVEL, EDGE_LEVEL = "BACKGROUND", -1, 0
local LINE_LAYER = "ARTWORK"
local WATCH_DEPTH, WALK_DEPTH = 3, 12
local SWEEP_DELAY = 0
local LIST_EVENTS = { "OnDataRangeChanged", "OnAcquiredFrame" }

local records = setmetatable({}, { __mode = "k" })
local watched = setmetatable({}, { __mode = "k" })
local owner = {}
local events
local queued = false
local Queue

local function On()
    return E.Active() and E.CleanArt()
end

local function Key(tex)
    local atlas = tex.GetAtlas and tex:GetAtlas()
    if atlas then return atlas:lower() end
    return tex.GetTexture and tex:GetTexture()
end

local function KeepHidden(tex, alpha)
    local rec = records[tex]
    if rec and rec.held and alpha ~= HIDDEN and On() then
        rec.alpha = alpha
        tex:SetAlpha(HIDDEN)
    end
end

local function Hold(tex, rec, on)
    if on then
        if not rec.hooked then
            rec.hooked = true
            hooksecurefunc(tex, "SetAlpha", KeepHidden)
        end
        if rec.alpha == nil then rec.alpha = tex:GetAlpha() end
        rec.held = true
        tex:SetAlpha(HIDDEN)
    elseif rec.held then
        rec.held = nil
        tex:SetAlpha(rec.alpha or OPAQUE)
        rec.alpha = nil
    end
end

local function Pixel(frame)
    return PixelUtil.GetNearestPixelSize(EDGE_SIZE, frame:GetEffectiveScale(), MIN_PIXELS)
end

local function Color(role)
    local colors = E.Colors(E.PaletteKey())
    return colors and colors[role]
end

local function ShowParts(rec, shown)
    if rec.card then
        rec.card.fill:SetShown(shown and rec.cardOn)
        for _, edge in ipairs(rec.card.edges) do edge:SetShown(shown and rec.cardOn) end
    end
    if rec.line then rec.line:SetShown(shown and rec.lineOn) end
end

local function Mirror(tex, rec)
    if rec.mirrored then return end
    rec.mirrored = true
    local function Follow() ShowParts(rec, tex:IsShown()) end
    hooksecurefunc(tex, "Show", Follow)
    hooksecurefunc(tex, "Hide", Follow)
    hooksecurefunc(tex, "SetShown", Follow)
end

local function MakeCard(tex)
    local parent = tex:GetParent()
    local px = Pixel(parent)
    local fill = parent:CreateTexture(nil, CARD_LAYER, nil, CARD_LEVEL)
    fill:SetAllPoints(tex)
    local top, bottom = parent:CreateTexture(nil, CARD_LAYER, nil, EDGE_LEVEL), parent:CreateTexture(nil, CARD_LAYER, nil, EDGE_LEVEL)
    local left, right = parent:CreateTexture(nil, CARD_LAYER, nil, EDGE_LEVEL), parent:CreateTexture(nil, CARD_LAYER, nil, EDGE_LEVEL)
    top:SetPoint("TOPLEFT", tex); top:SetPoint("TOPRIGHT", tex); top:SetHeight(px)
    bottom:SetPoint("BOTTOMLEFT", tex); bottom:SetPoint("BOTTOMRIGHT", tex); bottom:SetHeight(px)
    left:SetPoint("TOPLEFT", tex); left:SetPoint("BOTTOMLEFT", tex); left:SetWidth(px)
    right:SetPoint("TOPRIGHT", tex); right:SetPoint("BOTTOMRIGHT", tex); right:SetWidth(px)
    return { fill = fill, edges = { top, bottom, left, right } }
end

local function MakeLine(tex)
    local parent = tex:GetParent()
    local line = parent:CreateTexture(nil, LINE_LAYER)
    line:SetPoint("TOP", tex, "TOP")
    line:SetPoint("BOTTOM", tex, "BOTTOM")
    line:SetWidth(Pixel(parent))
    return line
end

local function PaintCard(rec, alpha)
    local fill, edge = Color(FILL_ROLE), Color(EDGE_ROLE)
    if not (fill and edge) then return end
    rec.card.fill:SetColorTexture(fill[1], fill[2], fill[3], alpha)
    for _, piece in ipairs(rec.card.edges) do piece:SetColorTexture(edge[1], edge[2], edge[3], alpha) end
end

local function PaintLine(rec)
    local edge = Color(EDGE_ROLE)
    if edge then rec.line:SetColorTexture(edge[1], edge[2], edge[3], OPAQUE) end
end

local function Apply(tex, on)
    local key = Key(tex)
    local fade, card, divider
    if key ~= nil then fade, card, divider = FADE[key], CARDS[key], DIVIDERS[key] end
    local rec = records[tex]
    if not (fade or card or divider or rec) then return end
    if not rec then
        rec = {}
        records[tex] = rec
    end
    local use = on and (fade or card or divider) and true or false
    Hold(tex, rec, use)
    rec.cardOn = use and card ~= nil
    rec.lineOn = use and divider ~= nil
    if rec.cardOn then
        rec.card = rec.card or MakeCard(tex)
        PaintCard(rec, card)
    end
    if rec.lineOn then
        rec.line = rec.line or MakeLine(tex)
        PaintLine(rec)
    end
    if rec.cardOn or rec.lineOn then Mirror(tex, rec) end
    ShowParts(rec, tex:IsShown())
end

local function IsList(frame)
    return type(frame.RegisterCallback) == "function" and type(frame.GetFrames) == "function"
end

local function Watch(frame)
    if watched[frame] then return end
    watched[frame] = true
    if frame.HookScript then frame:HookScript("OnShow", Queue) end
    if IsList(frame) then
        for _, name in ipairs(LIST_EVENTS) do pcall(frame.RegisterCallback, frame, name, Queue, owner) end
    end
end

local function Walk(frame, depth, on)
    if depth > WALK_DEPTH or (frame.IsForbidden and frame:IsForbidden()) then return end
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:GetObjectType() == "Texture" then Apply(region, on) end
    end
    if on and (depth <= WATCH_DEPTH or IsList(frame)) then Watch(frame) end
    for _, child in ipairs({ frame:GetChildren() }) do Walk(child, depth + 1, on) end
end

local function PageArt(on)
    local root = _G[SPELLBOOK_ROOT]
    local page = root and root[SPELLBOOK_PAGE]
    if not page then return end
    for _, key in ipairs(PAGE_ART) do
        local tex = page[key]
        if tex and tex.SetAlpha then
            local rec = records[tex]
            if not rec then
                rec = {}
                records[tex] = rec
            end
            Hold(tex, rec, on)
        end
    end
end

local function Sweep(all)
    local on = On()
    for _, name in ipairs(ROOTS) do
        local root = _G[name]
        if type(root) == "table" and root.GetRegions then
            if on then Watch(root) end
            if all or root:IsShown() then Walk(root, 0, on) end
        end
    end
    PageArt(on)
end

local function OnQueued()
    queued = false
    if On() then Sweep(false) end
end

function Queue()
    if queued or not On() then return end
    queued = true
    C_Timer.After(SWEEP_DELAY, OnQueued)
end

local function Release()
    for tex, rec in pairs(records) do
        Hold(tex, rec, false)
        rec.cardOn, rec.lineOn = false, false
        ShowParts(rec, false)
    end
end

function E.UpdateArt()
    if not On() then
        if events then events:UnregisterEvent("ADDON_LOADED") end
        Release()
        return
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", Queue)
    end
    events:RegisterEvent("ADDON_LOADED")
    Sweep(true)
end
