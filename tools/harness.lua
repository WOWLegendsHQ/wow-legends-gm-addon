-- Headless smoke-test harness: stub the 3.3.5a WoW API, load the addon in TOC
-- order, fire ADDON_LOADED + PLAYER_LOGIN, and dry-run BuildLine on every def.

unpack = table.unpack          -- 5.1 global the addon relies on
local MSGS, ERRORS, FMT_ERRORS = {}, {}, {}

-- ─── Frame / region stub ───────────────────────────────────────────────────
local FRAMES = {}
FONTS = {}          -- every FontString, with the name of its font object
local FrameMT
local methods = {}

local function newFrame()
    local f = { _scripts = {}, _events = {}, _shown = true }   -- new frames are shown, as in the game
    table.insert(FRAMES, f)
    return setmetatable(f, FrameMT)
end

function methods.GetText(self) return self._text or "" end
function methods.SetText(self, t) self._text = t; return self end
function methods.GetStringWidth() return 12 end
function methods.GetStringHeight() return 12 end
function methods.GetHeight() return 12 end
function methods.GetWidth() return 120 end
function methods.GetPoint() return "CENTER", nil, "CENTER", 0, 0 end
function methods.GetBottom() return 50 end
function methods.GetTop() return 100 end
function methods.GetLeft() return 0 end
function methods.GetRight() return 100 end
function methods.GetVerticalScroll() return 0 end
function methods.GetVerticalScrollRange() return 0 end
function methods.HasFocus() return false end
function methods.GetID(self) return self._id or 1 end
function methods.SetID(self, n) self._id = n; return self end
function methods.IsShown(self) return self._shown end
function methods.Show(self)
    if not self._shown then self._shown = true; if self._scripts.OnShow then self._scripts.OnShow(self) end end
    return self
end
function methods.Hide(self)
    if self._shown then self._shown = false; if self._scripts.OnHide then self._scripts.OnHide(self) end end
    return self
end
function methods.GetObjectType() return "Frame" end
function methods.GetName(self) return self._name end
function methods.CreateFontString(_, _, _, font)
    local f = newFrame(); f._font = font
    FONTS[#FONTS + 1] = f
    return f
end
function methods.SetFontObject(self, o) self._font = o and o._name; return self end
function methods.GetFont() return "Fonts\\FRIZQT__.TTF", 10, "" end
function methods.SetTextColor(self, r, g, b, a) self._color = { r, g, b, a }; return self end
function methods.GetTextColor(self) local c = self._color or { 1, 1, 1, 1 }; return c[1], c[2], c[3], c[4] end
function methods.NumLines() return 2 end
function methods.CreateTexture() return newFrame() end
function methods.GetFontString(self) self._fs = self._fs or newFrame(); return self._fs end
function methods.SetFontString(self, fs) self._fs = fs; return self end
function methods.GetScrollBar(self) self._sb = self._sb or newFrame(); return self._sb end
function methods.GetRegions() return end
function methods.RegisterEvent(self, e) self._events[e] = true; return self end
function methods.UnregisterEvent(self, e) self._events[e] = nil; return self end
function methods.UnregisterAllEvents(self) self._events = {}; return self end
function methods.SetScript(self, name, fn) self._scripts[name] = fn; return self end
function methods.HookScript(self, name, fn)
    local prev = self._scripts[name]
    self._scripts[name] = function(...) if prev then prev(...) end fn(...) end
    return self
end
function methods.GetScript(self, name) return self._scripts[name] end

-- No-op (chainable) setters/actions. Anything NOT listed here or above reads
-- as nil on a frame — matching real WoW, where unset fields (.data, ._name) are
-- nil rather than a callable. (A function __index would wrongly make `if not
-- self.data` always truthy.)
for _, name in ipairs({
    "ClearAllPoints", "ClearFocus", "EnableMouse", "EnableMouseWheel", "EnableKeyboard",
    "Raise", "RegisterForClicks", "RegisterForDrag", "SetAllPoints", "SetAlpha",
    "SetAutoFocus", "SetBackdrop", "SetBackdropBorderColor", "SetBackdropColor",
    "SetClampedToScreen", "SetCursorPosition", "SetDrawLayer", "SetFont", "CopyFontObject",
    "SetFontString", "SetFrameLevel", "SetFrameStrata", "SetHeight", "SetHighlightTexture",
    "SetJustifyH", "SetJustifyV", "SetMask", "SetMaxLetters", "SetMovable", "SetNormalTexture",
    "SetOwner", "SetParent", "SetPoint", "SetScale", "SetScrollChild", "SetSize",
    "SetButtonState", "SetTexCoord", "SetTextInsets", "SetTexture",
    "SetToplevel", "SetValue", "SetVertexColor", "SetVerticalScroll", "SetMinMaxValues",
    "SetWidth", "StartMoving", "StopMovingOrSizing", "AddLine", "AddMessage",
}) do
    methods[name] = function(self) return self end
end

FrameMT = { __index = methods }

-- ─── Globals ────────────────────────────────────────────────────────────────
CreateFrame = function(_, name) local f = newFrame(); f._name = name; if name then _G[name] = f end; return f end
UIParent = newFrame()
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) table.insert(MSGS, msg or "") end }
GameTooltip = newFrame()
StaticPopupDialogs = {}
StaticPopup_Show = function() return nil end
SlashCmdList = {}
YES, NO = "Yes", "No"

for i, n in ipairs({ "GameFontNormal", "GameFontNormalSmall", "GameFontNormalLarge",
    "GameFontHighlight", "GameFontHighlightSmall", "GameFontDisable", "GameFontDisableSmall" }) do
    _G[n] = newFrame(); _G[n]._name = n; _G[n]._color = { i / 10, 0.5, 0, 1 }
end
CreateFont = function(name) local f = newFrame(); f._name = name; _G[name] = f; return f end
-- The interface's own tooltip: Russian on another client must never write to it.
WLGM_TooltipTextLeft1, WLGM_TooltipTextLeft2 = newFrame(), newFrame()
TIP_SHOWN = 0
GameTooltip.Show = function(self) TIP_SHOWN = TIP_SHOWN + 1; return self end
StaticPopup1Text = newFrame()
StaticPopup_Resize = function() end

GetLocale = function() return LOCALE or "enUS" end
ReloadUI = function() end
GetTime = function() return 0 end
GetAddOnMetadata = function(_, key) return key == "Version" and "0.1.0" or "x" end
SendChatMessage = function() end
ChatFrame_OpenChat = function() end
PlaySound = function() end
IsShiftKeyDown = function() return false end
GetNumRaidMembers = function() return 0 end
GetNumPartyMembers = function() return 0 end
UnitName = function() return "Tester" end
UnitClass = function() return "Warrior", "WARRIOR" end
UnitIsPlayer = function() return true end
UnitFactionGroup = function() return "Alliance" end
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end

-- Faux scroll + dropdown API
FauxScrollFrame_GetOffset = function() return 0 end
FauxScrollFrame_Update = function() end
FauxScrollFrame_SetOffset = function() end
FauxScrollFrame_OnVerticalScroll = function(_, _, _, fn) if fn then pcall(fn) end end
UIDropDownMenu_SetWidth = function() end
UIDropDownMenu_JustifyText = function() end
UIDropDownMenu_Initialize = function(dd, fn) if fn then pcall(fn, dd, 1) end end
UIDropDownMenu_CreateInfo = function() return {} end
UIDropDownMenu_AddButton = function() end
UIDropDownMenu_SetText = function() end
UIDropDownMenu_SetSelectedValue = function() end

-- ─── Load addon in TOC order ────────────────────────────────────────────────
-- The list comes from the TOC itself. Language files that do not exist are
-- skipped, as in the game.
local files = {}
for raw in io.lines(BASE .. "/WoWLegends_GM.toc") do
    local line = raw:gsub("[\r\n]+$", "")
    if line:match("%.lua$") and not line:match("^#") then
        local rel = line:gsub("\\", "/")
        local fh = io.open(BASE .. "/" .. rel, "r")
        if fh then fh:close() end
        if fh or not rel:match("^Locales/") then files[#files + 1] = rel end
    end
end

local WLGM = {}
for _, rel in ipairs(files) do
    local chunk, lerr = loadfile(BASE .. "/" .. rel)
    if not chunk then
        table.insert(ERRORS, "LOAD " .. rel .. ": " .. tostring(lerr))
    else
        local ok, rerr = pcall(chunk, "WoWLegends_GM", WLGM)
        if not ok then table.insert(ERRORS, "RUN " .. rel .. ": " .. tostring(rerr)) end
    end
end

-- Dry-run BuildLine on every command def as rows are built (catches %s/arg
-- mismatches that only surface when a command is actually assembled).
if WLGM.CreateCommandRow then
    local orig = WLGM.CreateCommandRow
    WLGM.CreateCommandRow = function(parent, def)
        local vals = {}
        for _, a in ipairs(def.args or {}) do vals[a.key] = a.numeric and "1" or "x" end
        local ok, line = pcall(WLGM.BuildLine, def, vals)
        if not ok then
            table.insert(FMT_ERRORS, (def.id or def.label or "?") .. ": " .. tostring(line))
        end
        return orig(parent, def)
    end
end

-- Regression: LayoutRows must report real height even when #rows is an exact
-- multiple of rowsPerColumn (else stacked sections overlap).
if WLGM.LayoutRows then
    for _, rpc in ipairs({ 2, 3 }) do
        local fake = {}
        for i = 1, rpc * 2 do fake[i] = { id = "t" .. i, label = "NPC", format = ".x", group = "g" } end
        local h = WLGM.LayoutRows(newFrame(), fake, { yTop = 8, rowsPerColumn = rpc, columnWidth = 372 })
        if not h or h < 70 then
            table.insert(ERRORS, "LayoutRows height collapse: " .. (rpc * 2) .. " rows / " .. rpc .. "-col returned " .. tostring(h))
        end
    end
end

-- ─── Collect every text that goes through WLGM.T() (tools/gen_locale.py) ─────
-- TEXTS = { { tab id, text }, ... } in the order of the screen.
TEXTS = {}
if COLLECT then
    local ctx = "shared"
    local seen = {}
    WLGM._CollectTexts(function(text)
        if not seen[text] then seen[text] = true; TEXTS[#TEXTS + 1] = { ctx, text } end
    end)
    for _, tab in ipairs(WLGM.tabs) do WLGM.T(tab.label) end
    for _, tab in ipairs(WLGM.tabs) do
        local build = tab.builder
        tab.builder = function(...) ctx = tab.id; local ok, err = pcall(build, ...); ctx = "shared"; if not ok then error(err, 0) end end
    end
    local row = WLGM.CreateCommandRow
    WLGM.CreateCommandRow = function(parent, def)
        WLGM.T(def.label or def.id)
        for _, a in ipairs(def.args or {}) do
            WLGM.T(a.placeholder or a.key)
            if type(a.choices) == "table" then
                for _, c in ipairs(a.choices) do if type(c) == "table" and not c.raw then WLGM.T(c.text) end end
            end
        end
        if not def.tooltipDone then WLGM.T(def.tooltip) end
        return row(parent, def)
    end
    local choice = WLGM.CreateChoice
    WLGM.CreateChoice = function(parent, w, h, choices, ...)
        for _, c in ipairs(choices or {}) do if type(c) == "table" and not c.raw then WLGM.T(c.text) end end
        return choice(parent, w, h, choices, ...)
    end
end

-- ─── Fire events ────────────────────────────────────────────────────────────
local function fire(event, arg)
    for _, f in ipairs(FRAMES) do
        if f._events[event] and f._scripts.OnEvent then
            local ok, err = pcall(f._scripts.OnEvent, f, event, arg)
            if not ok then table.insert(ERRORS, "EVENT " .. event .. ": " .. tostring(err)) end
        end
    end
end
-- WAS_SHOWN: was the window open when the player logged out or reloaded?
FONTS = {}   -- not the rows of the LayoutRows test, built before the language is known
WoWLegendsGM_DB = { frame = { shown = WAS_SHOWN == true }, language = CHOICE }
fire("ADDON_LOADED", "WoWLegends_GM")
fire("PLAYER_LOGIN")

-- Regression (v0.6.0): the window must come back the way it was left.
do
    local want = WAS_SHOWN == true
    local is, saved = WoWLegendsGM_MainFrame:IsShown(), WoWLegendsGM_DB.frame.shown
    if is ~= want or saved ~= want then
        table.insert(ERRORS, string.format("window after login: was %s, now %s, saved %s", tostring(want), tostring(is), tostring(saved)))
    end
end

-- Fuzz: invoke every OnClick once (opens dropdowns, runs commands, switches
-- tabs/sub-tabs) to exercise click paths a build-only pass never reaches.
local CLICK_ERRORS = {}
local n = #FRAMES
for i = 1, n do
    local f = FRAMES[i]
    local fn = f._scripts and f._scripts.OnClick
    if fn then
        local ok, err = pcall(fn, f, "LeftButton")
        if not ok then table.insert(CLICK_ERRORS, tostring(err)) end
    end
end

-- Hover over everything once (tooltips).
for i = 1, n do
    local f = FRAMES[i]
    local fn = f._scripts and f._scripts.OnEnter
    if fn then
        local ok, err = pcall(fn, f)
        if not ok then table.insert(CLICK_ERRORS, "OnEnter: " .. tostring(err)) end
    end
end

-- Popups: the font goes on and off without an error.
for _, d in pairs(StaticPopupDialogs) do
    local dialog = newFrame(); dialog._name = "StaticPopup1"
    for _, fn in ipairs({ d.OnShow, d.OnHide }) do
        local ok, err = pcall(fn, dialog)
        if not ok then table.insert(CLICK_ERRORS, "popup: " .. tostring(err)) end
    end
end

-- Russian on a client without Cyrillic letters: no text may keep the main font.
-- Everywhere else only "Русский" in the language list may leave it.
do
    local swap = WLGM.locale == "ruRU" and GetLocale() ~= "ruRU"
    if swap and TIP_SHOWN > 0 then table.insert(ERRORS, "Russian text in the shared GameTooltip") end
    if not swap and TIP_SHOWN == 0 then table.insert(ERRORS, "no tooltip was shown") end
    for _, f in ipairs(FONTS) do
        local twin = tostring(f._font):match("^WLGM_") ~= nil
        local needs = GetLocale() ~= "ruRU" and tostring(f._text):find("[\208\209]") ~= nil
        if twin ~= (swap or needs) then
            table.insert(ERRORS, "font " .. tostring(f._font) .. " for: " .. tostring(f._text))
        end
        if twin then   -- the copy keeps the colour of the client's font object
            local own = { _G[f._font]:GetTextColor() }
            local base = { _G[f._font:gsub("^WLGM_", "")]:GetTextColor() }
            for i = 1, 4 do
                if own[i] ~= base[i] then table.insert(ERRORS, "colour of " .. f._font); break end
            end
        end
    end
end

-- ─── Report ─────────────────────────────────────────────────────────────────
RESULT = {
    tabs = WLGM.tabs and #WLGM.tabs or 0,
    catalog = WLGM.Catalog and #WLGM.Catalog or 0,
    teleports = WLGM.Teleports and #WLGM.Teleports or 0,
    locale = WLGM.locale,
    errors = ERRORS,
    fmt_errors = FMT_ERRORS,
    click_errors = CLICK_ERRORS,
    chat = MSGS,
}

WLGM_TEST = WLGM
