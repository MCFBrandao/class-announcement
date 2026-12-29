-- Tells your party or raid when you open a mage portal, and where it goes.

-- Every group portal in WoW Forever, by spell ID.
local PORTALS = {
	[10059] = "Stormwind",
	[11416] = "Ironforge",
	[11419] = "Darnassus",
	[11417] = "Orgrimmar",
	[11418] = "Undercity",
	[11420] = "Thunder Bluff",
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

local frame = CreateFrame("Frame")
-- Only the player's own casts: the game hides which spell other players cast.
frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
frame:SetScript("OnEvent", function(_, _, _, _, spellID)
	if isHidden(spellID) then
		return
	end

	local city = PORTALS[spellID]
	local channel = city and groupChannel()
	if not channel then
		return
	end

	if isChatBlocked() then
		print("Portal Announcement: the game is blocking addon chat right now, so your group was not told about the portal to " .. city .. ".")
		return
	end

	C_ChatInfo.SendChatMessage("Portal to " .. city .. " is open!", channel)
end)
