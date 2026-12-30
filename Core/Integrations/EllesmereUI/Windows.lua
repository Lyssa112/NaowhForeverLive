-- Windows.lua: More Windows, the game and addon windows EllesmereUI leaves alone, skinned through its Skinning API.
local ns = _G.NaowhForever
local E = ns.EUI

local SKIN_NAME = "NaowhForever"
local WINDOWS = {
    "GuildControlUI", "GuildBankFrame", "GuildInfoFrame", "CommunitiesGuildRecruitmentFrame",
    "CommunitiesGuildTextEditFrame", "CommunitiesAvatarPickerDialog", "TabardFrame", "GuildRegistrarFrame",
    "PetitionFrame", "PVPFrame", "BattlefieldFrame", "WorldStateScoreFrame", "PVPMatchScoreboard",
    "PVPMatchResults", "ArenaFrame", "ArenaRegistrarFrame", "QuestLogFrame", "QuestLogPopupDetailFrame",
    "TradeSkillFrame", "CraftFrame", "ChatConfigFrame", "ChannelFrame", "TimeManagerFrame", "ColorPickerFrame",
    "RaidInfoFrame", "RaidParentFrame", "HelpFrame", "ReportFrame", "KeyBindingFrame",
    "BtWQuestsFrame", "DBM_GUI_OptionsFrame",
}
local CLOSE_SUFFIX, TITLE_SUFFIX = "CloseButton", "TitleText"
local WIDGET_DEPTH = 3

local wanted = {}
for _, name in ipairs(WINDOWS) do wanted[name] = true end

local skin
local registered, panelsHooked = false, false
local done = setmetatable({}, { __mode = "k" })
local events

local function On()
    return E.Active() and E.MoreWindows()
end

local function Widgets(S, frame, depth)
    if depth > WIDGET_DEPTH then return end
    for _, child in ipairs({ frame:GetChildren() }) do
        if not (child.IsForbidden and child:IsForbidden()) then
            local kind = child:GetObjectType()
            if kind == "EditBox" then
                S.EditBox(child)
            elseif kind == "Button" and child.Left and child.Middle and child.Right and not child.TabTextures then
                S.Button(child)
            end
            Widgets(S, child, depth + 1)
        end
    end
end

local function Dress(S, frame, name)
    S.Shell(frame)
    local close = frame.CloseButton or _G[name .. CLOSE_SUFFIX]
    if close then S.CloseButton(close) end
    local title = (frame.TitleContainer and frame.TitleContainer.TitleText) or frame.TitleText or _G[name .. TITLE_SUFFIX]
    if title and title.SetTextColor then
        S.Font(title)
        S.White(title)
    end
    Widgets(S, frame, 0)
end

local function SkinWindow(name)
    local frame = _G[name]
    if not (skin and type(frame) == "table" and frame.GetObjectType and frame.CreateTexture) or done[frame] then return end
    done[frame] = true
    local ok, err = pcall(Dress, skin, frame, name)
    if not ok then geterrorhandler()(err) end
end

local function SkinAll()
    if not On() then return end
    for _, name in ipairs(WINDOWS) do SkinWindow(name) end
end

local function OnPanel(frame)
    if not (On() and type(frame) == "table" and frame.GetName) then return end
    local name = frame:GetName()
    if name and wanted[name] then SkinWindow(name) end
end

local function OnSkin(S)
    skin = S
    SkinAll()
end

function E.UpdateWindows()
    if not On() then
        if events then events:UnregisterEvent("ADDON_LOADED") end
        return
    end
    local EUI = _G.EllesmereUI
    if not registered then
        if type(EUI) ~= "table" or type(EUI.RegisterSkin) ~= "function" then return end
        registered = true
        EUI.RegisterSkin(SKIN_NAME, OnSkin)
    end
    if not panelsHooked and type(ShowUIPanel) == "function" then
        panelsHooked = true
        hooksecurefunc("ShowUIPanel", OnPanel)
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", SkinAll)
    end
    events:RegisterEvent("ADDON_LOADED")
    SkinAll()
end
