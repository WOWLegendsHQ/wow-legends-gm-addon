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

-- Tooltips. GameTooltip belongs to the whole interface and this client does not
-- give a line its old font back after SetFont, so Russian gets a tooltip of our
-- own there. Everyone else keeps GameTooltip.
local ownTip
function WLGM.Tip()
    if not swapping() then return GameTooltip end
    ownTip = ownTip or CreateFrame("GameTooltip", "WLGM_Tooltip", UIParent, "GameTooltipTemplate")
    return ownTip
end

function WLGM.ShowTip()
    local tip = WLGM.Tip()
    if tip ~= GameTooltip then
        for i = 1, tip:NumLines() do
            local l = _G["WLGM_TooltipTextLeft" .. i]
            local _, size, flags = l:GetFont()
            l:SetFont(CHAT_FONT, size, flags)
        end
    end
    tip:Show()
end

-- The shared popups: OnShow / OnHide of our two dialogs.
function WLGM.PopupFont(dialog, which)
    if not swapping() then return end
    local fs = _G[dialog:GetName() .. "Text"]
    fs:SetFontObject(_G[twin("GameFontHighlight")])
    StaticPopup_Resize(dialog, which)
end

function WLGM.PopupFontBack(dialog)
    if swapping() then _G[dialog:GetName() .. "Text"]:SetFontObject(GameFontHighlight) end
end
