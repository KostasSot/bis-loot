-- BisLoot: steps aside when another copy of Warmane BiS Gear is running (see Talents.lua).
if BisLootSkip then return end
-- BisLoot: finds out if a guildmate or group member runs a newer BisLoot (same way as SimpleSR).
--
-- Addons can't reach the internet, so versions are exchanged over the hidden addon channel
-- (prefix "BisLoot"):
--   * the guild already hears every copy's version: the guild list's "H:<version>" hello at
--     login and "A:<version>" answers (Guild.lua) are passed on here,
--   * when joining a raid or party every copy sends "VER:<version>" to the group once,
--   * whoever has a newer version whispers "VER:<version>" back to older copies (once each).
-- The newest version ever seen is saved (BisLootDB.latestVersion), so the notice also appears
-- when nobody with the new version is online. It shows the Update button in the window and a
-- chat message with a clickable [Update] link; both open a popup with the releases link.

local W = WarmaneBiSGear
local PREFIX = "BisLoot"
local U = {}
W.Update = U

U.latest = nil            -- newest version seen, if newer than ours

local notified = false
local repliedTo = {}      -- sender -> true: each older copy is told once per session
local sentToGroup = false

-- "1.2.10" -> 1, 2, 10 (nil if it isn't a version)
local function parse(v)
    local a, b, c = tostring(v or ""):match("^(%d+)%.(%d+)%.?(%d*)$")
    if not a then return nil end
    return tonumber(a), tonumber(b), tonumber(c) or 0
end

-- true if version a is newer than version b
function U.IsNewer(a, b)
    local a1, a2, a3 = parse(a)
    local b1, b2, b3 = parse(b)
    if not a1 or not b1 then return false end
    if a1 ~= b1 then return a1 > b1 end
    if a2 ~= b2 then return a2 > b2 end
    return a3 > b3
end

local function notify()
    if notified or not U.latest then return end
    notified = true
    print(("|cff6bc7ffBisLoot:|r version |cff40ff40%s|r is available (you have %s). |cff71d5ff|Hbisloot:update|h[Update]|h|r")
        :format(U.latest, W.ADDON_VERSION))
end

local function announce()
    if W.ShowUpdateNotice then W:ShowUpdateNotice() end
end

-- Remember a newer version (saved) and tell the player.
local function found(version)
    if not U.IsNewer(version, W.ADDON_VERSION) then return end
    if U.latest and not U.IsNewer(version, U.latest) then return end
    U.latest = version
    if W.db then W.db.latestVersion = version end
    announce()
    if U.ready then notify() end   -- before login is done, the login timer tells (chat is ready then)
end

local function send(channel, target)
    SendAddonMessage(PREFIX, "VER:" .. W.ADDON_VERSION, channel, target)
end

-- Every version heard from someone else, from any channel (also called by Guild.lua).
function U.Heard(sender, version)
    if not sender or sender == UnitName("player") or type(version) ~= "string" then return end
    sender = sender:match("^[^%-]+") or sender
    if U.IsNewer(version, W.ADDON_VERSION) then
        found(version)
    elseif U.IsNewer(W.ADDON_VERSION, version) and not repliedTo[sender] then
        -- they're behind: tell them (once per session)
        repliedTo[sender] = true
        send("WHISPER", sender)
    end
end

-- Testing aid (/bl testupdate): pretend a newer version exists, this session only.
function U.Simulate()
    local major, minor = parse(W.ADDON_VERSION)
    U.latest = ("%d.%d.0"):format(major or 0, (minor or 0) + 1)
    notified = false
    announce()
    notify()
end

-- ---------- events ----------
do
    local ev = CreateFrame("Frame")
    local loginAt
    ev:SetScript("OnUpdate", function(self)
        if loginAt and GetTime() >= loginAt then
            loginAt = nil
            U.ready = true
            notify()   -- a newer version saved from an earlier session, or heard meanwhile
            self:SetScript("OnUpdate", nil)
        end
    end)

    -- tell the group once per group we join (covers raiders from other guilds)
    local groupAt
    local gt = CreateFrame("Frame")
    gt:Hide()
    gt:SetScript("OnUpdate", function(self)
        if groupAt and GetTime() >= groupAt then
            groupAt = nil; self:Hide()
            if GetNumRaidMembers() > 0 then send("RAID") elseif GetNumPartyMembers() > 0 then send("PARTY") end
        end
    end)
    local function groupChanged()
        local grouped = GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0
        if not grouped then sentToGroup = false return end
        if sentToGroup then return end
        sentToGroup = true
        groupAt = GetTime() + 5
        gt:Show()
    end

    ev:RegisterEvent("PLAYER_LOGIN")
    ev:RegisterEvent("CHAT_MSG_ADDON")
    ev:RegisterEvent("RAID_ROSTER_UPDATE")
    ev:RegisterEvent("PARTY_MEMBERS_CHANGED")
    ev:SetScript("OnEvent", function(_, event, prefix, msg, channel, sender)
        if event == "PLAYER_LOGIN" then
            -- a newer version seen in an earlier session?
            local saved = W.db and W.db.latestVersion
            if saved and U.IsNewer(saved, W.ADDON_VERSION) then
                U.latest = saved
                announce()
            elseif W.db then
                W.db.latestVersion = nil   -- already updated
            end
            loginAt = GetTime() + 15
            groupChanged()
        elseif event == "CHAT_MSG_ADDON" then
            if prefix ~= PREFIX or type(msg) ~= "string" then return end
            local version = msg:match("^VER:(.+)$")
            if version then U.Heard(sender, version) end
        else
            groupChanged()
        end
    end)
end

-- ---------- the update popup ----------
-- How to update, with the release link ready to copy.
-- (Addons can't open a browser or download files, so this is as far as WoW allows.)
local POPUP = "BISLOOT_UPDATE"

local function editBoxOf(popup)
    return popup.editBox or _G[popup:GetName() .. "EditBox"]
end

local function selectLink(editBox)
    editBox:SetText(W.UPDATE_URL)
    editBox:SetFocus()
    editBox:HighlightText()
end

StaticPopupDialogs[POPUP] = {
    text = "|cff6bc7ffBisLoot|r %s\n\n"
        .. "1. Press Ctrl+C to copy the link below and open it in your browser.\n"
        .. "2. Download |cffffd100BisLoot.zip|r.\n"
        .. "3. Close WoW, extract it into Interface\\AddOns (replace the files), start WoW.",
    button1 = OKAY,
    hasEditBox = 1,
    editBoxWidth = 350,
    OnShow = function(self) selectLink(editBoxOf(self)) end,
    EditBoxOnTextChanged = function(self)
        -- keep the link intact if the player types into the box
        if self:GetText() ~= W.UPDATE_URL then selectLink(self) end
    end,
    EditBoxOnEnterPressed = function(self) self:GetParent():Hide() end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
}

function U.ShowPopup()
    local line
    if U.latest then
        line = ("version |cff40ff40%s|r is available (you have %s)."):format(U.latest, W.ADDON_VERSION)
    else
        line = ("you have version %s, no newer version seen in your guild or group."):format(W.ADDON_VERSION)
    end
    StaticPopup_Show(POPUP, line)
end

-- Make the [Update] chat link clickable.
local origSetItemRef = SetItemRef
SetItemRef = function(link, ...)
    if link == "bisloot:update" then
        U.ShowPopup()
        return
    end
    return origSetItemRef(link, ...)
end
