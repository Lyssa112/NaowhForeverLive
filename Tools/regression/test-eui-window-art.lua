-- Clean Window Art and More Windows (Core/Integrations/EllesmereUI/Art.lua and Windows.lua), run against the real
-- Core, Features and the rest of the EllesmereUI Palette with mock Blizzard windows. Run with Lua 5.1 from the
-- repository root.
local function Read(path)
    local f = assert(io.open(path, "rb"))
    local s = f:read("*a"); f:close()
    return s
end
local coreSource = Read("Core/Core.lua")
local featuresSource = Read("Core/Features.lua")
local PIECES = { "Palettes", "Data", "Engine", "Art", "Windows", "Follow", "Commands" }
local pieceSource = {}
for _, name in ipairs(PIECES) do pieceSource[name] = Read("Core/Integrations/EllesmereUI/" .. name .. ".lua") end

local cases = 0
local function Check(ok, label) assert(ok, label); cases = cases + 1 end

local function Rgb(r, g, b, a) return { r = r, g = g, b = b, a = a } end
local function Database()
    return { activeProfile = "Default", profiles = { Default = { addons = {} } },
        blizzWindowModernDefault = Rgb(0.5, 0.5, 0.5, 0.5), blizzWindowBackground = "default" }
end

-- a texture, with SetAlpha, Show and Hide as the game has them, so hooks on them run
local function Texture(parent, atlas, file)
    local t = { alpha = 1, shown = true, parent = parent, atlas = atlas, file = file }
    function t:GetObjectType() return "Texture" end
    function t:GetAtlas() return self.atlas end
    function t:GetTexture() return self.file end
    function t:SetAlpha(a) self.alpha = a end
    function t:GetAlpha() return self.alpha end
    function t:IsShown() return self.shown end
    function t:Show() self.shown = true end
    function t:Hide() self.shown = false end
    function t:SetShown(on) self.shown = on and true or false end
    function t:GetParent() return self.parent end
    function t:SetAllPoints() end
    function t:SetPoint() end
    function t:SetHeight() end
    function t:SetWidth() end
    function t:SetColorTexture(r, g, b, a) self.color = { r, g, b, a } end
    return t
end

local function Frame(name)
    local f = { name = name, regions = {}, children = {}, shown = true, scripts = {}, made = {} }
    function f:GetObjectType() return self.kind or "Frame" end
    function f:GetName() return self.name end
    function f:GetRegions() return unpack(self.regions) end
    function f:GetChildren() return unpack(self.children) end
    function f:IsShown() return self.shown end
    function f:IsForbidden() return false end
    function f:GetEffectiveScale() return 1 end
    function f:GetWidth() return self.width or 100 end
    function f:HookScript(event, fn) self.scripts[event] = fn end
    function f:CreateTexture()
        local t = Texture(self)
        self.made[#self.made + 1] = t
        return t
    end
    return f
end

local function Add(parent, region) parent.regions[#parent.regions + 1] = region; return region end
local function Child(parent, frame) parent.children[#parent.children + 1] = frame; return frame end

local function Load(opts)
    opts = opts or {}
    local frames, hooked, timers, skins, reported = {}, {}, {}, {}, {}
    local env = { now = 100 }
    local function NewFrame()
        local f = { events = {} }
        setmetatable(f, { __index = function() return function() end end })
        function f:SetScript(name, fn) self[name] = fn end
        function f:RegisterEvent(e) self.events[e] = true end
        function f:UnregisterEvent(e) self.events[e] = nil end
        frames[#frames + 1] = f
        return f
    end
    env.CreateFrame = NewFrame
    env.STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
    env.CreateColor = function(r, g, b, a) return { r, g, b, a } end
    env.GetTime = function() return env.now end
    env.InCombatLockdown = function() return false end
    env.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    env.hooksecurefunc = function(tbl, name, fn)
        if type(tbl) == "string" then tbl, name, fn = env, tbl, name end
        local original = tbl[name]
        hooked[#hooked + 1] = name
        tbl[name] = function(...)
            local a, b = original(...)
            fn(...)
            return a, b
        end
    end
    env.PixelUtil = { GetNearestPixelSize = function(size) return size end }
    env.ShowUIPanel = function(frame) frame.shown = true end
    env.C_AddOns = {
        DoesAddOnExist = function(name) return name == "EllesmereUI" end,
        IsAddOnLoaded = function() return false end,
    }
    env.geterrorhandler = function() return function(e) reported[#reported + 1] = tostring(e) end end
    env.print = function() end
    env.NaowhForeverDB = { account = opts.account or {}, profiles = {}, charActive = {} }
    env.EllesmereUIDB = Database()
    local eui = {}
    function eui.RefreshAllAddons() end
    for _, name in ipairs({ "SwitchProfile", "ApplyProfileData", "OnSpecSwitchComplete", "ImportProfile" }) do
        eui[name] = function() end
    end
    function eui.RegisterSkin(name, fn) skins[#skins + 1] = { name = name, fn = fn } end
    env.EllesmereUI = eui
    env.unpack = unpack
    env._G = env
    setmetatable(env, { __index = _G })
    local core = assert(loadstring(coreSource, "Core"))
    setfenv(core, env)
    core("NaowhForever")
    local features = assert(loadstring(featuresSource, "Features"))
    setfenv(features, env)
    features()
    local ns = env.NaowhForever
    ns.Print = function() end
    local before = #frames
    for _, name in ipairs(PIECES) do
        local chunk = assert(loadstring(pieceSource[name], name))
        setfenv(chunk, env)
        chunk("NaowhForever")
    end
    Check(#frames == before + 1, "loading makes only the palette's own frame")
    local state = { env = env, ns = ns, E = ns.EUI, frames = frames, hooked = hooked, timers = timers, skins = skins,
        reported = reported, boot = frames[#frames], base = #frames }
    function state.Run()
        while #timers > 0 do table.remove(timers, 1)() end
    end
    function state.Login()
        state.boot.OnEvent(state.boot, "ADDON_LOADED", "NaowhForever")
        if state.boot.events.PLAYER_LOGIN then state.boot.OnEvent(state.boot, "PLAYER_LOGIN") end
        state.Run()
    end
    function state.Event(name, ...)
        for _, f in ipairs(frames) do
            if f ~= state.boot and f.events[name] and f.OnEvent then f.OnEvent(f, name, ...) end
        end
        state.Run()
    end
    return state
end

-- the Spellbook, Collections and Progress Legacy as EllesmereUI leaves them
local function Windows(env)
    local spells = Frame("PlayerSpellsFrame")
    local book = Child(spells, Frame())
    spells.SpellBookFrame = book
    book.BookBGLeft = Add(book, Texture(book, nil, 1))
    book.BookBGRight = Add(book, Texture(book, nil, 2))
    book.BookBGLeft:SetAlpha(0.1)
    env.PlayerSpellsFrame = spells

    local collections = Frame("CollectionsJournal")
    local grid = Child(collections, Frame())
    local backdrop = Add(grid, Texture(grid, nil, 374154))
    local tile = Add(grid, Texture(grid, "collections-background-tile"))
    local model = Add(grid, Texture(grid, nil, 99))
    backdrop:SetAlpha(0.5)
    env.CollectionsJournal = collections

    local legacy = Frame("LegacySystemFrame")
    local page = Child(legacy, Frame())
    local pageBg = Add(page, Texture(page, "Legacy-Challenge-BG"))
    local divider = Add(page, Texture(page, "Legacy-Tree-Frame-divider-Vertical"))
    local list = Child(page, Frame())
    list.callbacks = {}
    function list:RegisterCallback(event, fn, owner) self.callbacks[event] = function() fn(owner) end end
    function list:GetFrames() return self.children end
    local card = Child(list, Frame())
    local cardBg = Add(card, Texture(card, "Legacy-Challenge-Cards"))
    local icon = Add(card, Texture(card, "Legacy-Tree-Frame-icon-frame"))
    env.LegacySystemFrame = legacy
    return { book = book, backdrop = backdrop, tile = tile, model = model, page = page, pageBg = pageBg,
        divider = divider, list = list, card = card, cardBg = cardBg, icon = icon, legacy = legacy }
end

-- Off -----------------------------------------------------------------------------------------------------------------
do
    local s = Load()
    local w = Windows(s.env)
    s.Login()
    s.E.UpdateArt()
    s.E.UpdateWindows()
    Check(#s.frames == s.base and #s.hooked == 0 and #s.skins == 0, "off: no frame, no hook, no skin registered")
    Check(w.book.BookBGLeft.alpha == 0.1 and w.pageBg.alpha == 1, "off: the art is left as it is")
    Check(s.E.CleanArt() == false and s.E.MoreWindows() == false, "both start off")
    s.E.SetEnabled(true)
    Check(#s.skins == 0 and w.pageBg.alpha == 1, "the palette alone leaves the art and the windows")
end

-- Clean Window Art ------------------------------------------------------------------------------------------------------
do
    local s = Load({ account = { euiPalette = true, euiPaletteState = { cleanArt = true } } })
    local w = Windows(s.env)
    s.Login()
    local E = s.E
    Check(E.CleanArt() and E.Active(), "on")
    Check(w.book.BookBGLeft.alpha == 0 and w.book.BookBGRight.alpha == 0, "the Spellbook's page art is hidden")
    Check(w.backdrop.alpha == 0 and w.tile.alpha == 0 and w.model.alpha == 1, "Appearances: the backdrop goes, the rest stays")
    Check(w.pageBg.alpha == 0 and w.icon.alpha == 1, "Legacy: the page art goes, the icons stay")
    w.book.BookBGLeft:SetAlpha(0.1)
    w.pageBg:SetAlpha(1)
    Check(w.book.BookBGLeft.alpha == 0 and w.pageBg.alpha == 0, "EllesmereUI setting the art back is undone")

    Check(w.cardBg.alpha == 0 and #w.card.made == 5, "a card becomes a flat panel with four edges")
    local fill = w.card.made[1]
    local bg = E.Colors(E.PaletteKey()).bg
    Check(fill.shown and fill.color[1] == bg[1] and fill.color[4] == 1, "painted the palette's background")
    Check(w.divider.alpha == 0 and #w.page.made == 1 and w.page.made[1].shown, "the divider becomes a plain line")
    w.cardBg:Hide()
    Check(not fill.shown, "the panel hides with its card")
    w.cardBg:Show()
    Check(fill.shown, "and shows with it")

    w.cardBg.atlas = "Legacy-Challenge-Cards-Disable"
    w.list.callbacks.OnAcquiredFrame()
    s.Run()
    Check(fill.color[4] == 0.55, "a list reusing the card for a locked challenge dims it")
    w.cardBg.atlas = "something-else"
    w.list.callbacks.OnDataRangeChanged()
    s.Run()
    Check(w.cardBg.alpha == 1 and not fill.shown, "a reused row with other art gets it back")
    w.cardBg.atlas = "Legacy-Challenge-Cards"
    w.legacy.scripts.OnShow()
    s.Run()
    Check(w.cardBg.alpha == 0 and fill.shown, "showing the window sweeps it again")

    w.book.BookBGLeft:SetAlpha(0.2)
    E.ChooseCleanArt(false)
    Check(w.book.BookBGLeft.alpha == 0.2 and w.backdrop.alpha == 0.5 and w.pageBg.alpha == 1,
        "off: the art comes back as its owner last set it")
    Check(not fill.shown and not w.page.made[1].shown, "and the panels and lines go")
    w.pageBg:SetAlpha(0.7)
    Check(w.pageBg.alpha == 0.7, "and nothing holds it any more")
    E.ChooseCleanArt(true)
    Check(w.pageBg.alpha == 0 and fill.shown, "on again")
    E.RestoreOriginal()
    Check(w.pageBg.alpha == 0.7 and w.book.BookBGLeft.alpha == 0.2 and not fill.shown, "restore gives the art back too")
    Check(#s.reported == 0, "no errors")
end

-- Windows that load later ---------------------------------------------------------------------------------------------
do
    local s = Load({ account = { euiPalette = true, euiPaletteState = { cleanArt = true } } })
    s.Login()
    local w = Windows(s.env)
    Check(w.pageBg.alpha == 1, "a window not there at login is not touched yet")
    s.Event("ADDON_LOADED", "Blizzard_LegacySystem")
    Check(w.pageBg.alpha == 0, "it is cleaned once its addon loads")
end

-- More Windows ----------------------------------------------------------------------------------------------------------
do
    local s = Load({ account = { euiPalette = true, euiPaletteState = { moreWindows = true } } })
    local shelled, buttons, edits = {}, {}, {}
    local S = {
        Shell = function(f) shelled[#shelled + 1] = f:GetName() or "?" end,
        CloseButton = function() end, Font = function() end, White = function() end,
        Button = function(b) buttons[#buttons + 1] = b end, EditBox = function(e) edits[#edits + 1] = e end,
    }
    local guild = Frame("GuildControlUI")
    local newRank = Child(guild, Frame())
    newRank.kind, newRank.Left, newRank.Middle, newRank.Right = "Button", {}, {}, {}
    local arrow = Child(guild, Frame())
    arrow.kind = "Button"
    local row = Child(guild, Frame())
    row.kind = "Button"
    row.GetFontString = function() return { GetText = function() return "A quest" end } end
    local tab = Child(guild, Frame())
    tab.kind, tab.Left, tab.Middle, tab.Right, tab.TabTextures = "Button", {}, {}, {}, {}
    local rankName = Child(guild, Frame())
    rankName.kind = "EditBox"
    s.env.GuildControlUI = guild
    s.Login()
    Check(#s.skins == 1 and s.skins[1].name == "NaowhForever", "registers one skin with EllesmereUI")
    s.skins[1].fn(S)
    Check(shelled[1] == "GuildControlUI", "a listed window is skinned")
    Check(#buttons == 1 and buttons[1] == newRank and #edits == 1,
        "its panel buttons and edit boxes, not its arrows, list rows or tabs")
    s.E.UpdateWindows()
    Check(#shelled == 1, "a window is skinned once")
    local bank = Frame("GuildBankFrame")
    s.env.GuildBankFrame = bank
    s.env.ShowUIPanel(bank)
    Check(shelled[2] == "GuildBankFrame", "a window made later is skinned when it opens")
    s.env.DBM_GUI_OptionsFrame = Frame("DBM_GUI_OptionsFrame")
    s.Event("ADDON_LOADED", "DBM-GUI")
    Check(shelled[3] == "DBM_GUI_OptionsFrame", "an addon's window is skinned when it loads")
    s.E.ChooseMoreWindows(false)
    s.env.TabardFrame = Frame("TabardFrame")
    s.env.ShowUIPanel(s.env.TabardFrame)
    s.Event("ADDON_LOADED", "Blizzard_TabardUI")
    Check(#shelled == 3, "off: nothing new is skinned")
    Check(#s.reported == 0, "no errors")
end

print(("test-eui-window-art: %d checks passed"):format(cases))
