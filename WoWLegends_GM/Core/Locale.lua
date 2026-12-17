-- WoWLegends_GM/Core/Locale.lua
-- Translations. Every text in the addon is written in English in the code and
-- passes through WLGM.T() on its way to the screen. A language file
-- (Locales\<code>.lua) maps the English text to the translated one; whatever it
-- does not have stays English. How to add a language: Locales\README.txt.

local addonName, WLGM = ...

-- The language codes of the 3.3.5a client. All are listed in the TOC, so a new
-- translation only has to be dropped into Locales\ under its code.
WLGM.localeNames = {
    enUS = "English", deDE = "Deutsch",
}
local ALIAS = { enGB = "enUS", esMX = "esES", esES = "esMX" }

local loaded = {}        -- code -> { name, strings }
local active             -- strings of the language in use
local collect            -- tools/gen_locale.py: called with every text used

-- Called by each language file.
function WLGM.AddLocale(code, name, strings)
    if type(code) ~= "string" or type(strings) ~= "table" then return end
    loaded[code] = strings
    WLGM.localeNames[code] = name or code
end

-- English text in, text of the current language out.
function WLGM.T(text)
    if type(text) ~= "string" or text == "" then return text end
    if collect then collect(text) end
    local t = active and active[text]
    if type(t) == "string" and t ~= "" then return t end
    return text
end

-- T() for texts with %s / %d in them. A translation with broken placeholders
-- falls back to English instead of raising an error.
function WLGM.TF(text, ...)
    local ok, out = pcall(string.format, WLGM.T(text), ...)
    if ok then return out end
    return string.format(text, ...)
end

local function pick(code)
    if code and loaded[code] then return code end
    local other = code and ALIAS[code]
    if other and loaded[other] then return other end
end

-- "auto" (or a language that is no longer installed) follows the game client.
function WLGM.InitLocale(choice)
    local code = (choice ~= "auto" and pick(choice)) or pick(GetLocale()) or "enUS"
    WLGM.locale = code
    active = loaded[code]
end

-- Codes of the installed languages, sorted, for the language dropdown.
function WLGM.InstalledLocales()
    local list = {}
    for code in pairs(loaded) do list[#list + 1] = code end
    table.sort(list)
    return list
end

-- Saves the choice. Texts are set while the window is built, so it needs a reload.
function WLGM.SetLanguage(choice)
    if choice ~= "auto" and not pick(choice) then return false end
    WLGM.db.language = choice
    return true
end

function WLGM._CollectTexts(fn) collect = fn end
function WLGM._LocaleStrings(code) return loaded[code] end
