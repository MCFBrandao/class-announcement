-- Tells your party or raid about the important spells you cast.

local POLYMORPH = { onTarget = "Polymorph cast on %s!", noName = "Polymorph cast!" }

-- What to say when you finish casting a spell, by spell ID.
-- Use a table like POLYMORPH for a spell whose target should be named.
local ANNOUNCEMENTS = {
	-- Mage: every group portal in WoW Forever
	[10059] = "Portal to Stormwind is open!",
	[11416] = "Portal to Ironforge is open!",
	[11419] = "Portal to Darnassus is open!",
	[11417] = "Portal to Orgrimmar is open!",
	[11418] = "Portal to Undercity is open!",
	[11420] = "Portal to Thunder Bluff is open!",
	-- Mage: every rank of Polymorph and its other forms
	[118] = POLYMORPH, -- Rank 1
	[12824] = POLYMORPH, -- Rank 2
	[12825] = POLYMORPH, -- Rank 3
	[12826] = POLYMORPH, -- Rank 4
	[28270] = POLYMORPH, -- Cow
	[28271] = POLYMORPH, -- Turtle
	[28272] = POLYMORPH, -- Pig
}

-- The game hides some values from addons, and even testing a hidden one is an error.
local function isHidden(value)
	return issecretvalue ~= nil and issecretvalue(value)
end

local function groupChannel()
	if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
		return "INSTANCE_CHAT"
	elseif IsInRaid() then
		return "RAID"
	elseif IsInGroup() then
		return "PARTY"
	end
end

-- The game stops addons from chatting at times, such as during boss fights.
local function isChatBlocked()
	local blocked = C_ChatInfo.InChatMessagingLockdown()
	return isHidden(blocked) or blocked
end

-- Target names by cast. Only the event that starts a cast names its target, which
-- can differ from your current target (mouseover macros, or switching mid-cast).
local targetNames = {}

local function rememberTarget(targetName, castGUID, spellID)
	if isHidden(spellID) or isHidden(castGUID) or type(ANNOUNCEMENTS[spellID]) ~= "table" then
		return
	end
	-- The game can hide the names of enemies, and a hidden name can't be sent to chat.
	if not isHidden(targetName) and targetName and targetName ~= "" then
		targetNames[castGUID] = targetName
	end
end

local function messageFor(castGUID, spellID)
	local announcement = ANNOUNCEMENTS[spellID]
	if type(announcement) ~= "table" then
		return announcement
	end

	local targetName
	if not isHidden(castGUID) then
		targetName = targetNames[castGUID]
		targetNames[castGUID] = nil
	end
	return targetName and announcement.onTarget:format(targetName) or announcement.noName
end

local frame = CreateFrame("Frame")
-- Only the player's own casts: the game hides which spell other players cast.
frame:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
frame:SetScript("OnEvent", function(_, event, _, ...)
	if event == "UNIT_SPELLCAST_SENT" then
		rememberTarget(...)
		return
	end

	local castGUID, spellID = ...
	if isHidden(spellID) then
		return
	end

	local message = messageFor(castGUID, spellID)
	local channel = message and groupChannel()
	if not channel then
		return
	end

	if isChatBlocked() then
		print("Class Announcements: the game is blocking addon chat right now, so your group did not see: " .. message)
		return
	end

	C_ChatInfo.SendChatMessage(message, channel)
end)
