-- Runs the addon against a stand-in for the game's API: lua5.1 tests/run.lua
local SECRET = {}
local state, sent, printed, onEvent
local registered = {}

LE_PARTY_CATEGORY_INSTANCE = 2
function issecretvalue(value) return value == SECRET end
function IsInRaid() return state.raid or false end
function IsInGroup(category)
	if category == LE_PARTY_CATEGORY_INSTANCE then return state.instance or false end
	return state.party or state.raid or state.instance or false
end
C_ChatInfo = {
	InChatMessagingLockdown = function() return state.blocked or false end,
	SendChatMessage = function(text, channel) sent[#sent + 1] = channel .. ": " .. text end,
}
function CreateFrame()
	return {
		RegisterEvent = function(_, event) registered[event] = true end,
		UnregisterEvent = function(_, event) registered[event] = nil end,
		RegisterUnitEvent = function(_, event, unit) registered[event] = unit end,
		SetScript = function(_, _, handler) onEvent = handler end,
	}
end

-- Stands in for the game's settings screen, with the behavior of Blizzard_Settings_Shared.
local screen, controls, shown, opened = {}, {}, false, nil
function CreateSettingsListSectionHeaderInitializer(name) return "# " .. name end
Settings = {
	VarType = { Boolean = "boolean" },
	RegisterVerticalLayoutCategory = function(name)
		assert(name == "Class Announcements")
		return { GetID = function() return 7 end }, { AddInitializer = function(_, item) screen[#screen + 1] = item end }
	end,
	RegisterAddOnSetting = function(_, variable, key, tbl, varType, name, default)
		assert(not controls[key] and variable == "ClassAnnouncements_" .. key and varType == type(default))
		if tbl[key] == nil then tbl[key] = default end
		controls[key] = { name = name, set = function(value) tbl[key] = value end }
		return controls[key]
	end,
	CreateCheckbox = function(_, setting, tooltip)
		assert(type(tooltip) == "string")
		screen[#screen + 1] = setting.name
	end,
	RegisterAddOnCategory = function() shown = true end,
	OpenToCategory = function(id) opened = id end,
}
SlashCmdList = {}
local inCombat = false
function InCombatLockdown() return inCombat end

dofile("ClassAnnouncements.lua")
onEvent({}, "ADDON_LOADED", "SomeOtherAddon")
assert(not shown and registered.ADDON_LOADED, "waits for its own saved settings")
ClassAnnouncementsDB = { magePolymorph = false } -- saved in an earlier session
onEvent(CreateFrame(), "ADDON_LOADED", "ClassAnnouncements")
assert(shown and not registered.ADDON_LOADED)
assert(table.concat(screen, ", ") == "# Mage, Portals, Polymorph")
assert(ClassAnnouncementsDB.magePortals == true and ClassAnnouncementsDB.magePolymorph == false)
assert(registered.UNIT_SPELLCAST_SENT == "player" and registered.UNIT_SPELLCAST_SUCCEEDED == "player")

local realPrint = print
local function start(spellID, target, castGUID)
	onEvent({}, "UNIT_SPELLCAST_SENT", "player", target, castGUID or "Cast-1", spellID)
end
local function cast(spellID, group, castGUID)
	state, sent, printed = group, {}, 0
	print = function() printed = printed + 1 end
	onEvent({}, "UNIT_SPELLCAST_SUCCEEDED", "player", castGUID or "Cast-1", spellID)
	print = realPrint
end
local count = 0
local function expect(name, message, notices)
	assert(sent[1] == message and #sent == (message and 1 or 0) and printed == (notices or 0), name)
	count = count + 1
end

start(118, "First")
cast(118, { party = true })
expect("saved choice is kept", nil)
controls.magePolymorph.set(true)
cast(118, { party = true })
expect("a silenced cast's target is forgotten", "PARTY: Polymorph cast!")
controls.magePortals.set(false)
cast(10059, { party = true })
expect("portals off", nil)
cast(10059, { party = true, blocked = true })
expect("portals off, chat blocked", nil)
start(118, "First")
cast(118, { party = true })
expect("portals off leaves polymorph on", "PARTY: Polymorph cast on First!")
controls.magePortals.set(true)

SlashCmdList.CLASSANNOUNCEMENTS("")
assert(SLASH_CLASSANNOUNCEMENTS1 == "/classannouncements" and opened == 7, "slash command")
opened, inCombat, printed = nil, true, 0
print = function() printed = printed + 1 end
SlashCmdList.CLASSANNOUNCEMENTS("")
print = realPrint
assert(opened == nil and printed == 1, "slash command in combat")

for spellID, city in pairs({
	[10059] = "Stormwind", [11416] = "Ironforge", [11419] = "Darnassus",
	[11417] = "Orgrimmar", [11418] = "Undercity", [11420] = "Thunder Bluff",
}) do
	cast(spellID, { party = true })
	expect(city, "PARTY: Portal to " .. city .. " is open!")
end
cast(10059, { raid = true })
expect("raid", "RAID: Portal to Stormwind is open!")
cast(10059, { raid = true, instance = true })
expect("instance group", "INSTANCE_CHAT: Portal to Stormwind is open!")
cast(10059, {})
expect("solo stays silent", nil)
cast(3561, { party = true })
expect("a teleport is not a portal", nil)
cast(SECRET, { party = true })
expect("hidden spell", nil)
cast(10059, { party = true, blocked = true })
expect("chat blocked", nil, 1)
cast(10059, { party = true, blocked = SECRET })
expect("chat block hidden", nil, 1)

for _, spellID in ipairs({ 118, 12824, 12825, 12826, 28270, 28271, 28272 }) do
	start(spellID, "Defias Pillager")
	cast(spellID, { party = true })
	expect("polymorph " .. spellID, "PARTY: Polymorph cast on Defias Pillager!")
end
cast(118, { party = true })
expect("an old target is not reused", "PARTY: Polymorph cast!")
start(118, SECRET)
cast(118, { party = true })
expect("hidden target name", "PARTY: Polymorph cast!")
start(118, "")
cast(118, { party = true })
expect("empty target name", "PARTY: Polymorph cast!")
start(118, "First", "Cast-1")
start(118, "Second", "Cast-2")
cast(118, { raid = true }, "Cast-1")
expect("queued cast keeps the first target", "RAID: Polymorph cast on First!")
cast(118, { raid = true }, "Cast-2")
expect("queued cast has its own target", "RAID: Polymorph cast on Second!")
start(SECRET, "First")
start(118, "First", SECRET)
cast(118, { party = true }, SECRET)
expect("hidden cast ID", "PARTY: Polymorph cast!")
start(118, "First")
cast(118, {})
expect("polymorph solo stays silent", nil)
start(118, "First")
cast(118, { party = true, blocked = true })
expect("polymorph chat blocked", nil, 1)
start(10059, "")
cast(10059, { party = true })
expect("portal with a start event", "PARTY: Portal to Stormwind is open!")

print(count .. " checks passed")
