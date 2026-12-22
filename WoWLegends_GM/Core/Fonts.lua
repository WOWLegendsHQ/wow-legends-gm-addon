-- WoWLegends_GM/Core/Fonts.lua
-- Russian on a client that is not Russian. The main font of the other clients
-- (FRIZQT__.TTF) has no Cyrillic letters, but the chat font ARIALN.TTF, which
-- every client has, does. So when Russian is chosen there, our texts use that
-- one. On a Russian client nothing is changed. Only our own texts are touched.

local addonName, WLGM = ...

local CHAT_FONT = "Fonts\\ARIALN.TTF"

local function clientHasCyrillic() return GetLocale() == "ruRU" end

-- Is Russian shown on a client whose main font cannot show it?
local function swapping() return WLGM.locale == "ruRU" and not clientHasCyrillic() end

local made = {}
local function twin(name)
    if made[name] then return made[name] end
    local base, own = _G[name], "WLGM_" .. name
    local f = CreateFont(own)
    f:CopyFontObject(base)
    local _, size, flags = base:GetFont()
    f:SetFont(CHAT_FONT, (size or 10) + 1, flags)   -- this font looks smaller
    f:SetTextColor(base:GetTextColor())   -- CopyFontObject leaves the colour out
    made[name] = own
    return own
end

-- Name of the font object to use for a text: every CreateFontString goes through it.
function WLGM.Font(name)
    return swapping() and twin(name) or name
end

-- SetText for a text that can be Russian while the addon is not ("Русский" in
-- the language list). name = font object the FontString normally has.
function WLGM.SetTextAnyFont(fs, text, name)
    if not clientHasCyrillic() and type(text) == "string" and text:find("[\208\209]") then
        fs:SetFontObject(_G[twin(name)])
    else
        fs:SetFontObject(_G[WLGM.Font(name)])
    end
    fs:SetText(text)
end

-- GameTooltip belongs to the whole interface: its lines get the font just before
-- they are shown and lose it as soon as the tooltip is cleared for the next owner.
local changed, hooked = 0, false
local function restoreTip()
    for i = 1, changed do
        local l = _G["GameTooltipTextLeft" .. i]
        if l then l:SetFontObject(i == 1 and GameTooltipHeaderText or GameTooltipText) end
    end
    changed = 0
end

function WLGM.ShowTip()
    if swapping() then
        if not hooked then hooked = true; GameTooltip:HookScript("OnTooltipCleared", restoreTip) end
        changed = GameTooltip:NumLines()
        for i = 1, changed do
            local l = _G["GameTooltipTextLeft" .. i]
            local _, size, flags = l:GetFont()
            l:SetFont(CHAT_FONT, size, flags)
        end
    end
    GameTooltip:Show()
end

-- Same for the shared popups: OnShow / OnHide of our two dialogs.
function WLGM.PopupFont(dialog, which)
    if not swapping() then return end
    local fs = _G[dialog:GetName() .. "Text"]
    fs:SetFontObject(_G[twin("GameFontHighlight")])
    StaticPopup_Resize(dialog, which)
end

function WLGM.PopupFontBack(dialog)
    if swapping() then _G[dialog:GetName() .. "Text"]:SetFontObject(GameFontHighlight) end
end
