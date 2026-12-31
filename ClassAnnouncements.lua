-- Tells your party or raid about the important spells you cast.

local ADDON_NAME = "Class Announcements"

-- The switches on the options screen, by class. Each key is also its name in the saved settings.
local OPTIONS = {
	{
		class = "Mage",
		{ key = "magePortals", name = "Portals", tooltip = "Tell your group where your portal goes when you open one." },
		{ key = "magePolymorph", name = "Polymorph", tooltip = "Tell your group who you cast Polymorph on." },
	},
}

local POLYMORPH = { option = "magePolymorph", onTarget = "Polymorph cast on %s!", noName = "Polymorph cast!" }

-- What to say when you finish casting a spell, by spell ID, and the option that turns it off.
-- Use onTarget and noName, like POLYMORPH, for a spell whose target should be named.
local ANNOUNCEMENTS = {
	-- Mage: every group portal in WoW Forever
	[10059] = { option = "magePortals", message = "Portal to Stormwind is open!" },
	[11416] = { option = "magePortals", message = "Portal to Ironforge is open!" },
	[11419] = { option = "magePortals", message = "Portal to Darnassus is open!" },
	[11417] = { option = "magePortals", message = "Portal to Orgrimmar is open!" },
	[11418] = { option = "magePortals", message = "Portal to Undercity is open!" },
	[11420] = { option = "magePortals", message = "Portal to Thunder Bluff is open!" },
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

-- The saved settings replace this table when the addon loads.
local settings = {}

-- Everything is announced unless it was turned off.
local function isEnabled(announcement)
	return settings[announcement.option] ~= false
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
	if isHidden(spellID) or isHidden(castGUID) then
		return
	end
	local announcement = ANNOUNCEMENTS[spellID]
	if not announcement or not announcement.onTarget then
		return
	end
	-- The game can hide the names of enemies, and a hidden name can't be sent to chat.
	if not isHidden(targetName) and targetName and targetName ~= "" then
		targetNames[castGUID] = targetName
	end
end

local function messageFor(castGUID, spellID)
	local announcement = ANNOUNCEMENTS[spellID]
	if not announcement then
		return
	end

	local targetName
	if not isHidden(castGUID) then
		targetName = targetNames[castGUID]
		targetNames[castGUID] = nil
	end
	if not isEnabled(announcement) then
		return
	elseif announcement.message then
		return announcement.message
	end
	return targetName and announcement.onTarget:format(targetName) or announcement.noName
end

-- Adds the options screen to the game's own settings, under Options > AddOns.
local function createOptionsScreen()
	local category, layout = Settings.RegisterVerticalLayoutCategory(ADDON_NAME)
	for _, group in ipairs(OPTIONS) do
		layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(group.class))
		for _, option in ipairs(group) do
			-- The game writes each change straight into the settings table.
			local setting = Settings.RegisterAddOnSetting(category, "ClassAnnouncements_" .. option.key, option.key,
				settings, Settings.VarType.Boolean, option.name, true)
			Settings.CreateCheckbox(category, setting, option.tooltip)
		end
	end
	Settings.RegisterAddOnCategory(category)

	SLASH_CLASSANNOUNCEMENTS1 = "/classannouncements"
	SlashCmdList.CLASSANNOUNCEMENTS = function()
		-- The game doesn't let addons open the settings during combat.
		if InCombatLockdown() then
			print(ADDON_NAME .. ": the options can't be opened during combat.")
			return
		end
		Settings.OpenToCategory(category:GetID())
	end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
-- Only the player's own casts: the game hides which spell other players cast.
frame:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
frame:SetScript("OnEvent", function(self, event, unitOrAddon, ...)
	if event == "ADDON_LOADED" then
		if unitOrAddon == "ClassAnnouncements" then
			self:UnregisterEvent("ADDON_LOADED")
			ClassAnnouncementsDB = ClassAnnouncementsDB or {}
			settings = ClassAnnouncementsDB
			createOptionsScreen()
		end
		return
	end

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
		print(ADDON_NAME .. ": the game is blocking addon chat right now, so your group did not see: " .. message)
		return
	end

	C_ChatInfo.SendChatMessage(message, channel)
end)
