-- BisLoot: steps aside when another copy of Warmane BiS Gear is running (see Talents.lua).
if BisLootSkip then return end
-- Warmane BiS Gear: core, saved settings, item tooltips, slash command, minimap button.
-- Not progressive: one list per spec, always the latest phase.

local ADDON = ...    -- "BisLoot" here
local W = {}
WarmaneBiSGear = W

W.CLASS_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
W.SLOT_LABEL = {
    Head = "Head", Neck = "Neck", Shoulder = "Shoulder", Back = "Back", Chest = "Chest",
    Shirt = "Shirt", Tabard = "Tabard", Wrist = "Wrist", MainHand = "Main Hand",
    SecondaryHand = "Off Hand", Hands = "Hands", Waist = "Waist", Legs = "Legs", Feet = "Feet",
    Finger0 = "Ring", Finger1 = "Ring", Trinket0 = "Trinket", Trinket1 = "Trinket", Ranged = "Ranged / Relic",
}

-- BisLoot: the look, "Frozen Throne". Deep night-blue panels, thin icy edges and frost light,
-- Wrath of the Lich King's icy blue as the accent, the game's Morpheus font for titles.
W.THEME = {
    ice      = { 0.42, 0.78, 1.00 },          -- accent: titles, active tab, highlights
    iceHex   = "|cff6bc7ff",
    iceDim   = { 0.56, 0.70, 0.81 },          -- secondary text (item sources)
    text     = { 0.85, 0.90, 0.95 },          -- plain text
    muted    = { 0.54, 0.64, 0.73 },          -- inactive tabs, subtitles
    good     = { 0.37, 0.88, 0.48 },          -- enchants
    bg       = { 0.031, 0.071, 0.11, 0.97 },  -- window
    panel    = { 0.04, 0.085, 0.13, 1 },      -- boxes inside the window (talent trees)
    card     = { 0.42, 0.78, 1.00, 0.04 },    -- item cards: frosted glass
    cardEdge = { 0.42, 0.78, 1.00, 0.14 },
    border   = { 0.42, 0.78, 1.00, 0.45 },    -- window edge
    line     = { 0.42, 0.78, 1.00, 0.18 },    -- separators, inner edges
    font      = "Fonts\\ARIALN.TTF",          -- text
    titleFont = "Fonts\\MORPHEUS.ttf",        -- logo and headings
}
W.BACKDROP = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
}
-- a flat window: dark fill, thin icy edge
function W.Skin(frame, fill, edge)
    local T = W.THEME
    frame:SetBackdrop(W.BACKDROP)
    fill, edge = fill or T.bg, edge or T.border
    frame:SetBackdropColor(fill[1], fill[2], fill[3], fill[4] or 1)
    frame:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge[4] or 1)
end
-- a boxed "x" close button in the top right corner
function W.CloseButton(parent, onClick)
    local T = W.THEME
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(26); b:SetHeight(26)
    b:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -10, -12)
    W.Skin(b, { 0, 0, 0, 0 }, { T.ice[1], T.ice[2], T.ice[3], 0.25 })
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetFont(T.font, 16, ""); t:SetPoint("CENTER", 0, 1); t:SetText("x")
    t:SetTextColor(T.muted[1], T.muted[2], T.muted[3])
    b:SetScript("OnEnter", function(self)
        t:SetTextColor(T.ice[1], T.ice[2], T.ice[3]); self:SetBackdropBorderColor(T.ice[1], T.ice[2], T.ice[3], 0.7)
    end)
    b:SetScript("OnLeave", function(self)
        t:SetTextColor(T.muted[1], T.muted[2], T.muted[3]); self:SetBackdropBorderColor(T.ice[1], T.ice[2], T.ice[3], 0.25)
    end)
    b:SetScript("OnClick", onClick or function() parent:Hide() end)
    return b
end

local function classColor(cls)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
    if not c then return "|cffffffff" end
    return string.format("|cff%02x%02x%02x", math.floor(c.r * 255 + 0.5), math.floor(c.g * 255 + 0.5), math.floor(c.b * 255 + 0.5))
end
W.classColor = classColor

-- ---------- origin ----------
-- Who made this and where to find them. Kept encoded (twice: here and in
-- UI.lua, two different ways) with a checksum, so it is not one search and
-- replace away. If the copies stop agreeing the addon will not open.
do
    local K = { 83, 17, 201, 9, 144, 61, 230, 5, 118 }
    local E = { 143, 83, 42, 124, 4, 166, 85, 115, 180, 115, 82, 53, 117, 249, 158, 84, 104, 219, 115, 90, 44, 110, 243, 175, 85, 124, 228, 115, 97, 63, 78, 176, 133, 71, 119, 218, 182, 128, 59, 110, 176, 132, 91, 110, 226, 183, 27, 13, 114, 3, 160, 85, 119, 218, 141, 49, 49, 125, 4, 173, 89, 63, 165, 130, 117, 50, 124, 243, 172, 88, 105, 164, 186, 120, 248, 60, 8, 146, 76, 91, 185, 184, 123, 49, 93, 154, 128, 88, 106, 218, 188, 133, 3, 41, 215, 175, 71, 123, 223, 184, 49, 246, 41, 4, 165, 88, 102, 228, 188, 127, 233, 54, 176, 148, 79, 127, 215, 203, 49, 246, 41, 224, 162, 75, 127, 239 }
    local function sum(s)
        local x = 7
        for i = 1, #s do x = (x * 31 + s:byte(i)) % 2147483647 end
        return x
    end
    local t = {}
    for i = 1, #E do t[i] = string.char((E[i] - K[(i - 1) % #K + 1]) % 256) end
    local plain = table.concat(t)
    W._sum = sum
    W._origin = (sum(plain) == 1199689054) and plain or nil
    W._SUM = 1199689054
end
function W:Origin()
    if not self._origin then return nil end
    local lines = {}
    for l in self._origin:gmatch("[^\n]+") do lines[#lines + 1] = l end
    return lines
end
function W:Intact() return self._origin ~= nil and self._originUI == self._origin end
function W:Refuse()
    print("|cffff5050BisLoot:|r this copy was modified and is switched off.")
end

function W:ClassName(cls)
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls]) or cls
end

-- Which specs list an item, by exact item id and by item name (so the
-- normal-mode copy of a heroic BiS item still says something useful).
function W:BuildIndex()
    self.byId, self.byName = {}, {}
    for cls, specs in pairs(WarmaneBiSGear_Data.specs) do
        for _, spec in ipairs(specs) do
            for slot, it in pairs(spec.gear) do
                local e = { cls = cls, spec = spec.name, slot = slot, source = it[6] or it[5] }
                self.byId[it[1]] = self.byId[it[1]] or {}
                table.insert(self.byId[it[1]], e)
                self.byName[it[2]] = self.byName[it[2]] or {}
                table.insert(self.byName[it[2]], e)
            end
        end
    end
end

local function joinSpecs(list)
    local seen, out = {}, {}
    for _, e in ipairs(list) do
        local label = classColor(e.cls) .. e.spec .. " " .. W:ClassName(e.cls) .. "|r"
        if not seen[label] then seen[label] = true; table.insert(out, label) end
    end
    table.sort(out)
    return table.concat(out, ", ")
end

local function addTooltipLines(tt)
    if not W.db or not W.db.tooltip or tt.__wbgDone or not W:Intact() then return end
    local name, link = tt:GetItem()
    if not link then return end
    local id = tonumber(link:match("item:(%d+)"))
    if not id then return end
    tt.__wbgDone = true
    local exact = W.byId[id]
    if exact then
        tt:AddLine("|cff00ccffWarmane BiS:|r " .. joinSpecs(exact), 1, 1, 1, true)
        if exact[1].source then tt:AddLine("|cff8cbfffSource:|r " .. exact[1].source, 1, 1, 1, true) end
    elseif name and W.byName[name] then
        tt:AddLine("|cff7f7f7fWarmane BiS (heroic version):|r " .. joinSpecs(W.byName[name]), 1, 1, 1, true)
        local src = W.byName[name][1].source
        if src then tt:AddLine("|cff8cbfffHeroic version from:|r " .. src, 1, 1, 1, true) end
    else
        return
    end
    tt:Show()
end

function W:HookTooltips()
    for _, tt in ipairs({ GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2 }) do
        if tt then
            tt:HookScript("OnTooltipSetItem", addTooltipLines)
            tt:HookScript("OnTooltipCleared", function(self) self.__wbgDone = nil end)
        end
    end
end

-- Hidden tooltip used only to ask the server about items the client has not cached yet.
function W:PrimeItems(spec)
    if not self.scan then
        self.scan = CreateFrame("GameTooltip", "WarmaneBiSGearScanTip", UIParent, "GameTooltipTemplate")
        self.scan:SetOwner(UIParent, "ANCHOR_NONE")
    end
    for _, it in pairs(spec.gear) do
        if not GetItemInfo(it[1]) then
            self.scan:SetOwner(UIParent, "ANCHOR_NONE")
            self.scan:SetHyperlink("item:" .. it[1] .. ":0:0:0:0:0:0:0")
        end
    end
    for _, it in pairs(spec.gear) do
        local list = {}
        for _, g in ipairs(it[8] or {}) do list[#list + 1] = g end
        if it[9] then list[#list + 1] = it[9] end   -- the enchant item (scroll, arcanum ...)
        for _, g in ipairs(list) do
            if not GetItemInfo(g[1]) then
                self.scan:SetOwner(UIParent, "ANCHOR_NONE")
                self.scan:SetHyperlink("item:" .. g[1] .. ":0:0:0:0:0:0:0")
            end
        end
    end
    for _, kind in ipairs({ "major", "minor" }) do
        for _, g in ipairs(spec.glyphs[kind]) do
            if not GetItemInfo(g[1]) then
                self.scan:SetOwner(UIParent, "ANCHOR_NONE")
                self.scan:SetHyperlink("item:" .. g[1] .. ":0:0:0:0:0:0:0")
            end
        end
    end
end

-- Pick the player's own class and the spec whose main tree matches the one
-- they have the most points in.
function W:DefaultSelection()
    local _, cls = UnitClass("player")
    local specs = WarmaneBiSGear_Data.specs[cls]
    if not specs then
        for _, c in ipairs(self.CLASS_ORDER) do
            if WarmaneBiSGear_Data.specs[c] then cls = c; specs = WarmaneBiSGear_Data.specs[c]; break end
        end
        return cls, 1
    end
    local best, bestPts = 1, -1
    for tab = 1, 3 do
        local _, _, pts = GetTalentTabInfo(tab)
        if (pts or 0) > bestPts then best, bestPts = tab, pts or 0 end
    end
    for i, spec in ipairs(specs) do
        if spec.tree == best then return cls, i end
    end
    return cls, 1
end

local function makeMinimapButton()
    local b = CreateFrame("Button", "WarmaneBiSGearMinimapButton", Minimap)
    b:SetWidth(31); b:SetHeight(31); b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(8)
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local icon = b:CreateTexture(nil, "BACKGROUND")
    icon:SetTexture("Interface\\Icons\\INV_Chest_Plate_26")
    icon:SetWidth(20); icon:SetHeight(20); icon:SetPoint("TOPLEFT", 7, -5)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetWidth(53); border:SetHeight(53); border:SetPoint("TOPLEFT")
    local function place()
        local a = math.rad(W.db.minimapAngle or 200)
        b:ClearAllPoints()
        b:SetPoint("CENTER", Minimap, "CENTER", 80 * math.cos(a), 80 * math.sin(a))
    end
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local s = Minimap:GetEffectiveScale()
            W.db.minimapAngle = math.deg(math.atan2(cy / s - my, cx / s - mx))
            place()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnClick", function(_, button)
        -- BisLoot: right-click, guild list (only for the ranks allowed to see it; anyone else gets the BiS window)
        if button == "RightButton" and W.Guild and W.Guild:CanView() then W.Guild:Toggle() else W:Toggle() end
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("|cff6bc7ffBisLoot|r")
        GameTooltip:AddLine("Click to open. Drag to move.", 1, 1, 1)
        if W.Guild and W.Guild:CanView() then GameTooltip:AddLine("Right-click: who in your guild has BisLoot.", 1, 1, 1) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    place()
    if W.db.hideMinimap then b:Hide() end
    W.minimapButton = b
end

function W:Toggle()
    if not self:Intact() then self:Refuse() return end
    if not self.frame then self:CreateUI() end
    if self.frame:IsShown() then self.frame:Hide() else self.frame:Show() end
end

local function findClass(word)
    word = word:lower():gsub("%s", "")
    for _, cls in ipairs(W.CLASS_ORDER) do
        local loc = W:ClassName(cls):lower():gsub("%s", "")
        if cls:lower() == word or loc == word or (word == "dk" and cls == "DEATHKNIGHT") then return cls end
    end
end

SLASH_WARMANEBISGEAR1 = "/bl"   -- BisLoot: /bl instead of /bis and /wbis
SlashCmdList.WARMANEBISGEAR = function(msg)
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local lower = msg:lower()
    if lower == "tooltip" then
        W.db.tooltip = not W.db.tooltip
        print("|cff6bc7ffBisLoot:|r item tooltip lines " .. (W.db.tooltip and "on" or "off"))
        return
    elseif lower == "minimap" then
        W.db.hideMinimap = not W.db.hideMinimap
        if W.minimapButton then if W.db.hideMinimap then W.minimapButton:Hide() else W.minimapButton:Show() end end
        return
    elseif lower == "update" or lower == "version" then
        local newer = W:NewerVersion()
        if newer then
            print("|cffffb000BisLoot:|r you are on " .. W.ADDON_VERSION .. ", " .. newer .. " is out.")
        else
            print("|cff6bc7ffBisLoot:|r version " .. W.ADDON_VERSION .. " (BiS data " .. (WarmaneBiSGear_Data.updated or "?") .. ")")
        end
        print("|cff6bc7ffBisLoot:|r " .. W.UPDATE_URL)
        return
    elseif lower == "bg" or lower == "background" then
        W.db.bg = not W.db.bg   -- BisLoot: off by default
        if W.frame then W:SetClassArt(W.cls) end
        print("|cff6bc7ffBisLoot:|r class background " .. (W.db.bg and "on" or "off"))
        return
    elseif lower == "stats" then
        if not W:Intact() then W:Refuse() return end
        if not W.frame then W:CreateUI() end
        W.frame:Show(); W:ShowTab(4)
        return
    elseif lower == "guild" then   -- BisLoot: who in the guild has it (Guild.lua)
        if W.Guild then W.Guild:Toggle() end
        return
    elseif lower == "help" then
        print("|cff6bc7ffBisLoot:|r /bl opens the window. /bl stats opens your hit / expertise caps and the stats to aim for. /bl <class> jumps to a class. /bl tooltip toggles the BiS line on item tooltips. /bl bg toggles the class background. /bl minimap toggles the minimap button. /bl guild (or /blguild) shows who in your guild has BisLoot.")
        return
    end
    if not W:Intact() then W:Refuse() return end
    if not W.frame then W:CreateUI() end
    if msg ~= "" then
        local cls = findClass(msg)
        if cls and WarmaneBiSGear_Data.specs[cls] then
            W.frame:Show(); W:Select(cls, 1); return
        end
        print("|cff6bc7ffBisLoot:|r no list for '" .. msg .. "' yet.")
        return
    end
    W:Toggle()
end

-- ---------- your talents and glyphs, for Raids Logs Report ----------
-- Raids Logs Report's Talents Check compares raiders' talents with the BiS
-- builds. It can inspect talents itself, but 3.3.5a cannot inspect glyphs, so
-- this addon says your own: talents in the BiS trees' order and glyph spells,
-- on the "WBGT" addon prefix, to your raid or party. Nothing else is sent.
local REPORT = "WBGT"

-- ---------- am I out of date? ----------
-- 3.3.5a addons cannot reach the internet, so the only way to know a newer
-- version exists is to hear it from someone running one. Everyone in the raid
-- or party sends their version along with their talents; the highest one we
-- have ever heard is kept, so it still shows after a solo login.
--
-- The link below is built into the addon and is never taken from a message:
-- anyone in your group can claim any version number they like, and the worst
-- that can do is nag you about an update that is not out yet. It can never
-- point you somewhere else.
W.VERSION = "1.9.1"   -- BisLoot: the Warmane BiS Gear version this copy is (sent in the WBGT raid report)
W.ADDON_VERSION = GetAddOnMetadata(ADDON, "Version") or "0.0.0"   -- BisLoot's own version, from the .toc
W.EMBEDDED = false   -- BisLoot: its own addon, not built into another one
W.UPDATE_URL = "https://github.com/KostasSot/bis-loot/releases/latest"   -- BisLoot: its releases

-- "1.8.1" -> { 1, 8, 1 }; nil for anything that is not a plain version
local function parseVersion(v)
    if type(v) ~= "string" or not v:match("^%d+%.%d+[%.%d]*$") or #v > 12 then return nil end
    local p = {}
    for n in v:gmatch("%d+") do
        local x = tonumber(n)
        if not x or x > 99 or #p >= 4 then return nil end
        p[#p + 1] = x
    end
    return (#p >= 2) and p or nil
end

-- is a newer than b
local function isNewer(a, b)
    local x, y = parseVersion(a), parseVersion(b)
    if not x or not y then return false end
    for i = 1, math.max(#x, #y) do
        local m, n = x[i] or 0, y[i] or 0
        if m ~= n then return m > n end
    end
    return false
end
W._isNewer = isNewer

function W:NewerVersion()
    local seen = self.db and self.db.seenVersion
    if seen and isNewer(seen, self.VERSION) then return seen end
    return nil
end

-- Called with every version heard, and once at login for the stored one.
function W:SawVersion(v)
    if true then return end   -- BisLoot: no "update Warmane BiS Gear" nag (this copy is updated with BisLoot)
    if not parseVersion(v) or not isNewer(v, self.VERSION) then return end
    if self.db then
        if not self.db.seenVersion or isNewer(v, self.db.seenVersion) then self.db.seenVersion = v end
    end
    if not self.toldOutdated then
        self.toldOutdated = true
        print("|cffffb000BisLoot:|r you are on " .. self.VERSION .. ", " .. v
              .. " is out. Get it at " .. self.UPDATE_URL .. "  (/bl update)")
    end
    if self.ShowUpdateNotice then self:ShowUpdateNotice() end
end
local function myTalents()
    local _, cls = UnitClass("player")
    local trees = WarmaneBiSGear_Talents and WarmaneBiSGear_Talents[cls]
    if not trees then return nil end
    local group = GetActiveTalentGroup and GetActiveTalentGroup() or 1
    local ranks = {}
    for tab = 1, (GetNumTalentTabs() or 0) do
        for i = 1, (GetNumTalents(tab) or 0) do
            local n, _, _, _, r = GetTalentInfo(tab, i, false, false, group)
            if n then ranks[n] = r or 0 end
        end
    end
    local out = {}
    for ti, tree in ipairs(trees) do
        local d = {}
        for i, t in ipairs(tree.t) do d[i] = tostring(math.min(9, ranks[t[4]] or 0)) end
        out[ti] = table.concat(d)
    end
    return cls, out
end
W.MyTalents = function() return myTalents() end

function W:SendReport()
    if not self:Intact() then return end
    local chan = (GetNumRaidMembers() > 0 and "RAID") or (GetNumPartyMembers() > 0 and "PARTY") or nil
    if not chan then return end
    local cls, d = myTalents()
    if not cls then return end
    SendAddonMessage(REPORT, ("T:%s:%s.%s.%s"):format(cls, d[1] or "", d[2] or "", d[3] or ""), chan)
    local ids = {}
    for i = 1, 6 do
        -- major glyphs only (type 1); Raids Logs Report's Talents Check ignores minor glyphs
        local enabled, gtype, spellId = GetGlyphSocketInfo(i)
        if enabled and spellId and gtype == 1 then ids[#ids + 1] = tostring(spellId) end
    end
    SendAddonMessage(REPORT, "G:" .. table.concat(ids, ","), chan)
    -- same channel as the rest: your raid or party, never wider
    SendAddonMessage(REPORT, "V:" .. self.VERSION, chan)
    self.reportedAt = GetTime()
end

-- Sent a little after a change, never more than once every 10 seconds, and
-- after a random 0-3s when asked, so a raid does not answer all at once.
do
    local rep = CreateFrame("Frame")
    rep:Hide()
    local due = nil
    local function schedule(delay)
        local at = GetTime() + delay
        if W.reportedAt and at < W.reportedAt + 10 then at = W.reportedAt + 10 end
        if not due or at < due then due = at end
        rep:Show()
    end
    rep:SetScript("OnUpdate", function(self)
        if due and GetTime() >= due then due = nil; self:Hide(); W:SendReport() end
    end)
    local wasGrouped = false
    rep:SetScript("OnEvent", function(_, event, prefix, msg)
        if event == "CHAT_MSG_ADDON" then
            if prefix == REPORT and msg == "?" then schedule(math.random() * 3)
            elseif prefix == REPORT and type(msg) == "string" and msg:sub(1, 2) == "V:" then
                W:SawVersion(msg:sub(3))
            end
        elseif event == "RAID_ROSTER_UPDATE" or event == "PARTY_MEMBERS_CHANGED" then
            local g = GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0
            if g and not wasGrouped then schedule(3) end
            wasGrouped = g
        else
            schedule(3)
        end
    end)
    for _, e in ipairs({ "CHAT_MSG_ADDON", "RAID_ROSTER_UPDATE", "PARTY_MEMBERS_CHANGED", "PLAYER_ENTERING_WORLD",
                         "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED",
                         "GLYPH_ADDED", "GLYPH_REMOVED", "GLYPH_UPDATED" }) do
        pcall(rep.RegisterEvent, rep, e)
    end
    W._reportFrame = rep
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(self, event, name)
    if name ~= ADDON then return end
    -- BisLoot: settings live in BisLootDB. First time only, take over what Bastion's copy had saved.
    if not BisLootDB then
        BisLootDB = {}
        local old = BastionDB and BastionDB.wbg
        if type(old) == "table" then for k, v in pairs(old) do BisLootDB[k] = v end end
    end
    W.db = BisLootDB
    if W.db.tooltip == nil then W.db.tooltip = true end
    -- a version we heard about before; drop it once this copy has caught up
    if W.db.seenVersion and not W._isNewer(W.db.seenVersion, W.VERSION) then W.db.seenVersion = nil end
    W:BuildIndex()
    W:HookTooltips()
    -- BisLoot: its own minimap button (/bl minimap hides it)
    makeMinimapButton()
    self:UnregisterEvent("ADDON_LOADED")
end)
