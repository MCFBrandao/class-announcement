-- Tells your party or raid about the important spells you cast.

-- What to say when you finish casting a spell, by spell ID.
local ANNOUNCEMENTS = {
	-- Mage: every group portal in WoW Forever
	[10059] = "Portal to Stormwind is open!",
	[11416] = "Portal to Ironforge is open!",
	[11419] = "Portal to Darnassus is open!",
	[11417] = "Portal to Orgrimmar is open!",
	[11418] = "Portal to Undercity is open!",
	[11420] = "Portal to Thunder Bluff is open!",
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

	local message = ANNOUNCEMENTS[spellID]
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
