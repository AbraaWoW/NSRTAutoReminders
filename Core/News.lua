local ADDON_NAME, EP = ...
local L = setmetatable({}, { __index = function(_, k) return (EP.L or {})[k] or k end })

--[[----------------------------------------------------------------------
  NSRT AutoReminders — News de la 14.0.0

  Affichee UNE fois par compte (puis via /ar news) : les notes completes
  integrees ont disparu de l'addon, et le joueur doit savoir pourquoi. Le
  message recu est reproduit tel quel, sans traduction.
------------------------------------------------------------------------]]

local function Warn(msg) print("|cFF33CCFFAutoReminders|r: |cFFFFB347" .. msg .. "|r") end

local NOTICE_ID = "notes-removal-14.0.0"

local RECEIVED_MESSAGE = [[Hey, Mitch from WoWUtils (Viserio Cooldowns). I've reviewed NSRTAutoReminders and its public repository. The addon bundles plans from our Library, including community-authored plans and our Supporter Templates. WoWUtils has not authorized this collection or redistribution.
Your build script identifies wowutils.com as its source, collects plans through our internal Library endpoints, ranks them using our copy statistics and republishes them through automated addon releases. This is the type of bulk collection and redistribution prohibited by sections 6 and 7 of our terms: https://wowutils.com/terms-of-service
We're happy for players to export, share and use individual raid notes. What's not permitted is systematically collecting and redistributing our Library as a bundled dataset. Your CurseForge listing credits Viserio, but does not identify WoWUtils
Please stop the automated collection and redistribution immediately, and remove the scraped WoWUtils dataset, including the Season 1 archive, from the addon, repository and publicly available releases. Please confirm by Thursday, 17 December, how you're addressing this and when the updated release will be available.
We're not asking you to discontinue the addon or remove independently sourced data. We'd prefer to resolve this directly, but if we can't, we'll pursue the appropriate platform reporting and legal]]

StaticPopupDialogs["NSRTAUTOREMINDERS_REMOVAL_NOTICE"] = {
    text = "%s",
    button1 = OKAY or "OK",
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    OnAccept = function()
        NSRTAutoRemindersDB = NSRTAutoRemindersDB or {}
        NSRTAutoRemindersDB.noticeSeen = NOTICE_ID
    end,
}

function EP.ShowRemovalNotice(force)
    NSRTAutoRemindersDB = NSRTAutoRemindersDB or {}
    if not force and NSRTAutoRemindersDB.noticeSeen == NOTICE_ID then return end
    local text = L["AutoReminders 14.0: the built-in full raid notes have been removed from the addon following this message:"]
        .. "\n\n" .. RECEIVED_MESSAGE
    Warn(L["The built-in full raid notes have been removed. To use your own notes, import them directly in NSRT. Details: /ar news"])
    StaticPopup_Show("NSRTAUTOREMINDERS_REMOVAL_NOTICE", text)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    C_Timer.After(5, function() EP.ShowRemovalNotice(false) end)
end)
