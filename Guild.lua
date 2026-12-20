-- BisLoot: steps aside when another copy of Warmane BiS Gear is running (see Talents.lua).
if BisLootSkip then return end
-- BisLoot: guild tracking. Shows which guild members have BisLoot installed.
--
-- Every copy says hello to the guild at login ("H:<version>") on the "BisLoot"
-- addon prefix. Anyone can ask the online guild "who has it?" ("Q:<version>");
-- every copy online answers once ("A:<version>") after a random 1-5 s, so a big
-- guild does not answer all at once. Only the guild channel is used, and only
-- the BisLoot version is sent. What has been heard is kept in BisLootDB.guild
-- per guild, with the time last seen, so members who are offline now still show.
--
-- /blguild (or /bl guild, or right-click the minimap button) opens the list.

local W = WarmaneBiSGear
local PREFIX = "BisLoot"
local G = {}
W.Guild = G

G.live = {}        -- this session: name -> version, for members heard before the guild name was known

-- Only these guild ranks see the guild list (the sidebar box, /blguild, /bl guild, minimap right-click).
-- Everyone else's copy still answers "who has it?", so the list stays complete for those who can see it.
-- Rank names, lower case.
G.ALLOWED_RANKS = { kindred = true, jedi = true, thor = true }

function G:CanView()
    if not IsInGuild() then return false end
    local _, rank = GetGuildInfo("player")
    return rank ~= nil and self.ALLOWED_RANKS[rank:lower()] == true
end

local function guildKey()
    local g = GetGuildInfo("player")
    if not g or g == "" then return nil end
    return g .. " - " .. (GetRealmName() or "?")
end

-- the saved list for the current guild (nil when not in a guild, or not known yet)
function G:Store()
    local key = guildKey()
    if not key or not W.db then return nil end
    W.db.guild = W.db.guild or {}
    W.db.guild[key] = W.db.guild[key] or {}
    local s = W.db.guild[key]
    for name, v in pairs(self.live) do      -- heard before we knew the guild name
        s[name] = s[name] or {}
        s[name].v, s[name].t = v.v, v.t
    end
    wipe(self.live)
    return s
end

local function record(name, version)
    if not name or name == "" then return end
    name = name:match("^[^%-]+") or name    -- drop a realm suffix, if any
    if type(version) ~= "string" or #version > 12 then version = "?" end
    local s = G:Store()
    local e = { v = version, t = time() }
    if s then
        s[name] = s[name] or {}
        s[name].v, s[name].t = e.v, e.t
    else
        G.live[name] = e
    end
    G.online = G.online or {}
    G.online[name] = GetTime()
    if G.frame and G.frame:IsShown() then G:Refresh() end
    if W.UpdateGuildBox then W:UpdateGuildBox() end   -- the box in the BiS window's sidebar
end

local function send(kind)
    if not IsInGuild() then return end
    SendAddonMessage(PREFIX, kind .. ":" .. W.ADDON_VERSION, "GUILD")
end

-- ask the online guild who has it; at most once every 30 s
function G:Query()
    if not IsInGuild() then
        print("|cff6bc7ffBisLoot:|r you are not in a guild.")
        return
    end
    if self.queriedAt and GetTime() - self.queriedAt < 30 then
        print("|cff6bc7ffBisLoot:|r already asked the guild a moment ago, answers are still coming in.")
        return
    end
    self.queriedAt = GetTime()
    self.online = {}
    record(UnitName("player"), W.ADDON_VERSION)
    send("Q")
    if GuildRoster then GuildRoster() end
end

-- an answer to a question, sent after a random delay, never more than once every 10 s
do
    local t = CreateFrame("Frame")
    t:Hide()
    local due
    t:SetScript("OnUpdate", function(self)
        if due and GetTime() >= due then
            due = nil; self:Hide()
            G.answeredAt = GetTime()
            send("A")
        end
    end)
    function G:ScheduleAnswer()
        if due then return end
        if self.answeredAt and GetTime() - self.answeredAt < 10 then return end
        due = GetTime() + 1 + math.random() * 4
        t:Show()
    end
end

-- ---------- events ----------
do
    local ev = CreateFrame("Frame")
    local helloAt
    ev:SetScript("OnUpdate", function(self)
        if helloAt and GetTime() >= helloAt then
            helloAt = nil
            record(UnitName("player"), W.ADDON_VERSION)
            send("H")
            self:SetScript("OnUpdate", nil)
        end
    end)
    ev:RegisterEvent("PLAYER_LOGIN")
    ev:RegisterEvent("CHAT_MSG_ADDON")
    ev:RegisterEvent("GUILD_ROSTER_UPDATE")
    ev:RegisterEvent("PLAYER_GUILD_UPDATE")
    ev:SetScript("OnEvent", function(_, event, prefix, msg, channel, sender)
        -- rank known (or changed, or guild left): show or hide the sidebar box, close the list if no longer allowed
        if event == "GUILD_ROSTER_UPDATE" or event == "PLAYER_GUILD_UPDATE" then
            if W.UpdateGuildBox then W:UpdateGuildBox() end
            if G.frame and G.frame:IsShown() and not G:CanView() then G.frame:Hide() end
        end
        if event == "PLAYER_LOGIN" then
            helloAt = GetTime() + 8        -- the guild channel is not ready the moment you log in
            if GuildRoster then GuildRoster() end
        elseif event == "CHAT_MSG_ADDON" then
            if prefix ~= PREFIX or channel ~= "GUILD" or type(msg) ~= "string" then return end
            local kind, version = msg:match("^(%a):(.*)$")
            if not kind then return end
            if sender ~= UnitName("player") then
                record(sender, version)
                if W.Update then W.Update.Heard(sender, version) end   -- newer BisLoot out? (VersionCheck.lua)
            end
            if kind == "Q" and sender ~= UnitName("player") then G:ScheduleAnswer() end
        elseif event == "GUILD_ROSTER_UPDATE" then
            if G.frame and G.frame:IsShown() then G:Refresh() end
        end
    end)
end

-- ---------- the window ----------
local ROWS, ROW_H = 18, 18

local function ago(t)
    local d = time() - (t or 0)
    if d < 3600 then return math.max(1, math.floor(d / 60)) .. " min ago" end
    if d < 86400 then return math.floor(d / 3600) .. " h ago" end
    return math.floor(d / 86400) .. " d ago"
end

-- every guild member (online and offline) with what we know of them
function G:Rows()
    local s = self:Store() or {}
    local rows, have, onlineHave, total = {}, 0, 0, 0
    local n = GetNumGuildMembers and GetNumGuildMembers(true) or 0
    for i = 1, n do
        local name, rank, _, level, _, _, _, _, online, _, cls = GetGuildRosterInfo(i)
        if name then
            name = name:match("^[^%-]+") or name
            total = total + 1
            local e = s[name]
            if e then have = have + 1; if online then onlineHave = onlineHave + 1 end end
            if self.showAll or e or online then
                rows[#rows + 1] = { name = name, rank = rank, level = level, cls = cls, online = online, e = e }
            end
        end
    end
    table.sort(rows, function(a, b)
        if (a.e ~= nil) ~= (b.e ~= nil) then return a.e ~= nil end
        if (a.online and true or false) ~= (b.online and true or false) then return a.online and true or false end
        return a.name < b.name
    end)
    return rows, have, onlineHave, total
end

function G:Refresh()
    local f = self.frame
    if not f then return end
    local rows, have, onlineHave, total = self:Rows()
    f.rows = rows
    if not IsInGuild() then
        f.summary:SetText("You are not in a guild.")
    else
        f.summary:SetText(("|cff40ff40%d|r of %d members have BisLoot (|cff40ff40%d|r online now)"):format(have, total, onlineHave))
    end
    FauxScrollFrame_Update(f.scroll, #rows, ROWS, ROW_H)
    local off = FauxScrollFrame_GetOffset(f.scroll)
    for i = 1, ROWS do
        local line, r = f.lines[i], rows[off + i]
        if r then
            local c = r.cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[r.cls]
            line.name:SetText(r.name)
            if c then line.name:SetTextColor(c.r, c.g, c.b) else line.name:SetTextColor(1, 1, 1) end
            if not r.online then line.name:SetAlpha(0.55) else line.name:SetAlpha(1) end
            line.rank:SetText(r.rank or "")
            if r.e then
                local heardNow = self.online and self.online[r.name]
                line.status:SetText("|cff40ff40Installed|r v" .. tostring(r.e.v)
                    .. (heardNow and "" or ("  |cff9d9d9d" .. ago(r.e.t) .. "|r")))
            elseif r.online then
                line.status:SetText("|cffff5050Not seen|r")
            else
                line.status:SetText("|cff9d9d9dNot seen (offline)|r")
            end
            line:Show()
        else
            line:Hide()
        end
    end
end

function G:CreateUI()
    local f = CreateFrame("Frame", "BisLootGuildFrame", UIParent)
    f:SetWidth(420); f:SetHeight(ROWS * ROW_H + 120)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    local T = W.THEME
    W.Skin(f)
    f:EnableMouse(true); f:SetMovable(true); f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    table.insert(UISpecialFrames, "BisLootGuildFrame")

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetFont(STANDARD_TEXT_FONT, 15, "")
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText("BisLoot")
    title:SetTextColor(T.ice[1], T.ice[2], T.ice[3])
    local sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sub:SetPoint("LEFT", title, "RIGHT", 8, -1)
    sub:SetText("guild members")
    sub:SetTextColor(T.muted[1], T.muted[2], T.muted[3])

    W.CloseButton(f)

    f.summary = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.summary:SetPoint("TOPLEFT", 14, -36)
    f.summary:SetTextColor(T.text[1], T.text[2], T.text[3])

    local function header(x, text)
        local h = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        h:SetPoint("TOPLEFT", x, -56); h:SetText(text:upper())
        h:SetTextColor(T.ice[1], T.ice[2], T.ice[3])
    end
    header(14, "Name"); header(134, "Rank"); header(234, "BisLoot")
    local sep = f:CreateTexture(nil, "ARTWORK")
    sep:SetTexture(T.line[1], T.line[2], T.line[3], T.line[4]); sep:SetHeight(1)
    sep:SetPoint("TOPLEFT", 10, -67); sep:SetPoint("TOPRIGHT", -10, -67)

    f.lines = {}
    for i = 1, ROWS do
        local l = CreateFrame("Frame", nil, f)
        l:SetHeight(ROW_H); l:SetWidth(380)
        l:SetPoint("TOPLEFT", 10, -70 - (i - 1) * ROW_H)
        l.name = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        l.name:SetPoint("LEFT", 4, 0); l.name:SetWidth(116); l.name:SetJustifyH("LEFT")
        l.rank = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        l.rank:SetPoint("LEFT", 124, 0); l.rank:SetWidth(96); l.rank:SetJustifyH("LEFT")
        l.rank:SetTextColor(T.muted[1], T.muted[2], T.muted[3])
        l.status = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        l.status:SetPoint("LEFT", 224, 0); l.status:SetWidth(160); l.status:SetJustifyH("LEFT")
        f.lines[i] = l
    end

    local scroll = CreateFrame("ScrollFrame", "BisLootGuildScroll", f, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 10, -70)
    scroll:SetPoint("BOTTOMRIGHT", -32, 44)
    scroll:SetScript("OnVerticalScroll", function(self, offset)
        FauxScrollFrame_OnVerticalScroll(self, offset, ROW_H, function() G:Refresh() end)
    end)
    f.scroll = scroll

    -- a flat button: dark fill, icy edge, brighter on hover
    local check = CreateFrame("Button", nil, f)
    check:SetWidth(110); check:SetHeight(22)
    check:SetPoint("BOTTOMLEFT", 12, 12)
    W.Skin(check, T.panel, T.border)
    local ct = check:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ct:SetPoint("CENTER"); ct:SetText("Check now")
    ct:SetTextColor(T.ice[1], T.ice[2], T.ice[3])
    check:SetScript("OnMouseDown", function() ct:SetPoint("CENTER", 1, -1) end)
    check:SetScript("OnMouseUp", function() ct:SetPoint("CENTER") end)
    check:SetScript("OnClick", function() G:Query(); G:Refresh() end)
    check:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(T.ice[1], T.ice[2], T.ice[3], 0.9)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Ask the online guild")
        GameTooltip:AddLine("Everyone online with BisLoot answers within a few seconds.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    check:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(T.border[1], T.border[2], T.border[3], T.border[4])
        GameTooltip:Hide()
    end)

    local all = CreateFrame("CheckButton", "BisLootGuildShowAll", f, "UICheckButtonTemplate")
    all:SetWidth(24); all:SetHeight(24)
    all:SetPoint("LEFT", check, "RIGHT", 16, 0)
    _G[all:GetName() .. "Text"]:SetText("Show offline members without it")
    all:SetScript("OnClick", function(self) G.showAll = self:GetChecked() and true or false; G:Refresh() end)

    f:SetScript("OnShow", function() if GuildRoster then GuildRoster() end; G:Refresh() end)
    self.frame = f
end

function G:Toggle()
    if not self:CanView() then
        print("|cff6bc7ffBisLoot:|r the guild list is only for the Kindred, Jedi and Thor ranks.")
        return
    end
    if not self.frame then self:CreateUI() end
    if self.frame:IsShown() then
        self.frame:Hide()
    else
        self.frame:Show()
        if not self.queriedAt and IsInGuild() then self:Query() end   -- first open this session: ask right away
    end
end

SLASH_BISLOOTGUILD1 = "/blguild"
SlashCmdList.BISLOOTGUILD = function() G:Toggle() end
