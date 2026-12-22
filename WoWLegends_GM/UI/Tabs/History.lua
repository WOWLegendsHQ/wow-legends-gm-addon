-- WoWLegends_GM/UI/Tabs/History.lua
-- The last commands you sent. Click any to re-run it.

local addonName, WLGM = ...

WLGM.RegisterTab({
    id = "history", label = "History",
    builder = function(parent)
        local top = CreateFrame("Frame", nil, parent)
        top:SetPoint("TOPLEFT", parent, "TOPLEFT", 4, -4)
        top:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -4, -4)
        top:SetHeight(24)
        local hint = top:CreateFontString(nil, "OVERLAY", WLGM.Font("GameFontNormalSmall"))
        hint:SetPoint("LEFT", top, "LEFT", 4, 0)
        hint:SetText(WLGM.colors.muted .. WLGM.T("Click a line to re-run it.") .. WLGM.colors.reset)
        local clear = WLGM.MakeFlatButton(top, 110, 20, WLGM.T("Clear history"), { justify = "CENTER" })
        clear:SetPoint("RIGHT", top, "RIGHT", 0, 0)
        clear:SetScript("OnClick", function() WLGM.ClearHistory() end)

        local area = CreateFrame("Frame", nil, parent)
        area:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, -4)
        area:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
        local scroll, content = WLGM.CreateScrollContent(area)

        local empty = content:CreateFontString(nil, "OVERLAY", WLGM.Font("GameFontDisable"))
        empty:SetPoint("TOP", content, "TOP", 0, -40)
        empty:SetText(WLGM.T("No commands sent yet this session."))

        local function reRun(line)
            line = WLGM.Trim(line)
            if line == "" then return end
            if line:sub(1, 1) == "$" then
                WLGM.RunBotOrder(line:gsub("^%$", ""), { scope = "party" })
            else
                WLGM.RunCommand(line)
            end
        end

        local pool = {}
        local function refresh()
            for _, b in ipairs(pool) do b:Hide() end
            local hist = WLGM.GetHistory()
            if #hist == 0 then empty:Show(); content:SetHeight(200); return end
            empty:Hide()
            local y = -4
            for i, line in ipairs(hist) do
                local b = pool[i]
                if not b then
                    b = WLGM.MakeFlatButton(content, 800, 22, "", { padLeft = 8 })
                    b:SetPoint("TOPLEFT", content, "TOPLEFT", 4, 0)
                    pool[i] = b
                end
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", content, "TOPLEFT", 4, y)
                b:SetWidth(800)
                b.label:SetText((line:sub(1, 1) == "$" and WLGM.colors.label or WLGM.colors.accent) .. line .. WLGM.colors.reset)
                b._line = line
                b:SetScript("OnClick", function(self) reRun(self._line) end)
                b:Show()
                y = y - 24
            end
            content:SetHeight(math.max(-y + 8, 200))
        end
        WLGM.RefreshHistoryTab = refresh
        refresh()
    end,
    onShow = function() if WLGM.RefreshHistoryTab then WLGM.RefreshHistoryTab() end end,
})
