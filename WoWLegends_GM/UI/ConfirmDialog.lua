-- WoWLegends_GM/UI/ConfirmDialog.lua
-- One confirm popup shared by every danger=true command.

local addonName, WLGM = ...

StaticPopupDialogs["WLGM_CONFIRM_CMD"] = {
    text = "%s",   -- set below, once the language is known
    button1 = YES,
    button2 = NO,
    OnAccept = function(self)
        local line = self.data
        if line and line ~= "" then WLGM._ExecuteRaw(line) end
    end,
    OnShow = function(self) WLGM.PopupFont(self, "WLGM_CONFIRM_CMD") end,
    OnHide = function(self) WLGM.PopupFontBack(self) end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,   -- avoid UIParent taint on 3.3.5a
    showAlert = true,
}

-- After a language change: the texts are set while the window is built.
StaticPopupDialogs["WLGM_RELOAD_UI"] = {
    text = "%s",
    button1 = YES,
    button2 = NO,
    OnAccept = function() ReloadUI() end,
    OnShow = function(self) WLGM.PopupFont(self, "WLGM_RELOAD_UI") end,
    OnHide = function(self) WLGM.PopupFontBack(self) end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

function WLGM.AskReload()
    StaticPopup_Show("WLGM_RELOAD_UI", "|cffffc94dWoW Legends GM|r\n\n" .. WLGM.T("Reload the interface now to change the language?"))
end

WLGM.AddLogin(function()
    StaticPopupDialogs["WLGM_CONFIRM_CMD"].text = "|cffffc94dWoW Legends GM|r\n\n"
        .. WLGM.T("Run this command?"):gsub("%%", "%%%%") .. "\n\n|cffffd100%s|r"
end)
