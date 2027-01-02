-- Tells your party or raid about the important spells you cast.

local ADDON_NAME, ns = ...

ns.TITLE = "Class Announcements"

-- Every announcement, by class, in the order of the options window.
--   key      its name in the saved settings
--   message  what it says: {target} is who the spell was cast on, {city} is where a portal goes
--   unnamed  what it says instead when the game hides the target's name
--   sample   stand-ins for the preview in the options window
--   spells   its spell IDs, or for portals the city of each spell ID
--   atStart  announce when the cast starts, not when it finishes
--   useTarget  the cast itself doesn't name its target, so take the player's current target
ns.OPTIONS = {
	{
		class = "Mage",
		{
			key = "magePortals", name = "Portals",
			message = "Portal to {city} is open!", sample = { city = "Stormwind" },
			cities = {
				[10059] = "Stormwind", [11416] = "Ironforge", [11419] = "Darnassus",
				[11417] = "Orgrimmar", [11418] = "Undercity", [11420] = "Thunder Bluff",
			},
		},
		{
			key = "magePolymorph", name = "Polymorph",
			message = "Polymorph cast on {target}!", unnamed = "Polymorph cast!", sample = { target = "Defias Pillager" },
			spells = { 118, 12824, 12825, 12826, 28270, 28271, 28272 }, -- Ranks 1 to 4, Cow, Turtle, Pig
		},
		{
			key = "mageCounterspell", name = "Counterspell",
			message = "Counterspell cast on {target}!", unnamed = "Counterspell cast!", sample = { target = "Defias Pillager" },
			spells = { 2139 },
		},
	},
	{
		class = "Warlock",
		{
			key = "warlockSummon", name = "Ritual of Summoning", useTarget = true,
			message = "Summoning {target}! Please help click the portal.", unnamed = "Summoning! Please help click the portal.",
			sample = { target = "Jaina" },
			spells = { 698 },
		},
		{
			key = "warlockSoulstone", name = "Soulstone",
			message = "Soulstone is on {target}!", unnamed = "Soulstone used!", sample = { target = "Jaina" },
			spells = { 20707, 20762, 20763, 20764, 20765 }, -- Using a Minor, Lesser, normal, Greater or Major Soulstone
		},
	},
	{
		class = "Priest",
		{
			key = "priestResurrection", name = "Resurrection", atStart = true,
			message = "Resurrecting {target}!", unnamed = "Casting Resurrection!", sample = { target = "Jaina" },
			spells = { 2006, 2010, 10880, 10881, 20770 },
		},
	},
	{
		class = "Paladin",
		{
			key = "paladinRedemption", name = "Redemption", atStart = true,
			message = "Resurrecting {target}!", unnamed = "Casting Redemption!", sample = { target = "Jaina" },
			spells = { 7328, 10322, 10324, 20772, 20773 },
		},
	},
	{
		class = "Shaman",
		{
			key = "shamanAncestralSpirit", name = "Ancestral Spirit", atStart = true,
			message = "Resurrecting {target}!", unnamed = "Casting Ancestral Spirit!", sample = { target = "Jaina" },
			spells = { 2008, 20609, 20610, 20776, 20777 },
		},
	},
	{
		class = "Druid",
		{
			key = "druidRevive", name = "Revive", atStart = true,
			message = "Resurrecting {target}!", unnamed = "Casting Revive!", sample = { target = "Jaina" },
			spells = { 437138, 1237948, 1237949, 1237950, 1237951 },
		},
		{
			key = "druidRebirth", name = "Rebirth", atStart = true,
			message = "Rebirth on {target}!", unnamed = "Casting Rebirth!", sample = { target = "Jaina" },
			spells = { 20484, 20739, 20742, 20747, 20748 },
		},
	},
}

-- The option of each spell ID, and the city of each portal.
local OPTION_BY_SPELL, CITY_BY_SPELL = {}, {}
for _, group in ipairs(ns.OPTIONS) do
	for _, option in ipairs(group) do
		for _, spellID in ipairs(option.spells or {}) do
			OPTION_BY_SPELL[spellID] = option
		end
		for spellID, city in pairs(option.cities or {}) do
			OPTION_BY_SPELL[spellID], CITY_BY_SPELL[spellID] = option, city
		end
	end
end

-- The most bytes the game allows in one chat message.
local MAX_MESSAGE = 255

-- The game hides some values from addons, and even testing a hidden one is an error.
local function isHidden(value)
	return issecretvalue ~= nil and issecretvalue(value)
end

-- The saved settings replace this table when the addon loads.
ns.settings = {}

-- Everything is announced unless it was turned off.
function ns.IsOn(option)
	return ns.settings[option.key] ~= false
end

-- The player's own text for an announcement, if they wrote one.
function ns.CustomMessage(option)
	return ns.settings.messages and ns.settings.messages[option.key]
end

function ns.SetCustomMessage(option, text)
	if not text:find("%S") or text == option.message then
		text = nil
	end
	ns.settings.messages = ns.settings.messages or {}
	ns.settings.messages[option.key] = text
end

-- The announcement as the group sees it. Leave out values.target when the name is not known.
function ns.BuildMessage(option, values)
	local text = ns.CustomMessage(option)
	if not text then
		text = (option.unnamed and not values.target) and option.unnamed or option.message
	end
	text = text:gsub("{(%a+)}", function(word)
		word = word:lower()
		return values[word] or (word == "target" and option.unnamed and "my target") or nil
	end)
	if #text > MAX_MESSAGE then
		-- Don't leave half of an accented letter at the end.
		text = text:sub(1, MAX_MESSAGE + 1):gsub("[^\128-\191][\128-\191]*$", "")
	end
	return text
end

-- "party" or "raid" limits announcements to that kind of group.
local function isWantedHere()
	local where = ns.settings.where
	if where == "party" then
		return not IsInRaid()
	elseif where == "raid" then
		return IsInRaid()
	end
	return true
end

local function groupChannel()
	if not isWantedHere() then
		return
	elseif IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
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
	local option = OPTION_BY_SPELL[spellID]
	if not option or not option.unnamed then
		return
	end
	if option.useTarget then
		targetName = UnitName("target")
	end
	-- The game can hide the names of enemies, and a hidden name can't be sent to chat.
	if not isHidden(targetName) and targetName and targetName ~= "" and targetName ~= UNKNOWNOBJECT then
		targetNames[castGUID] = targetName
	end
end

local function takeTarget(castGUID)
	if isHidden(castGUID) then
		return
	end
	local targetName = targetNames[castGUID]
	targetNames[castGUID] = nil
	return targetName
end

local function announce(atStart, castGUID, spellID)
	local option = not isHidden(spellID) and OPTION_BY_SPELL[spellID]
	if not option or (option.atStart or false) ~= atStart then
		return
	end
	local targetName = takeTarget(castGUID)
	local channel = ns.IsOn(option) and groupChannel()
	if not channel then
		return
	end

	local message = ns.BuildMessage(option, { target = targetName, city = CITY_BY_SPELL[spellID] })
	if isChatBlocked() then
		print(ns.TITLE .. ": the game is blocking addon chat right now, so your group did not see: " .. message)
		return
	end
	C_ChatInfo.SendChatMessage(message, channel)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
-- Only the player's own casts: the game hides which spell other players cast.
frame:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
frame:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
frame:SetScript("OnEvent", function(self, event, unitOrAddon, ...)
	if event == "ADDON_LOADED" then
		if unitOrAddon == ADDON_NAME then
			self:UnregisterEvent("ADDON_LOADED")
			ClassAnnouncementsDB = ClassAnnouncementsDB or {}
			ns.settings = ClassAnnouncementsDB
			ns.RegisterOptions()
		end
	elseif event == "UNIT_SPELLCAST_SENT" then
		rememberTarget(...)
	else
		announce(event == "UNIT_SPELLCAST_START", ...)
	end
end)
