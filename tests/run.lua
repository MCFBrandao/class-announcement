-- Runs the addon against a stand-in for the game's API: lua5.1 tests/run.lua
local SECRET = {}
local state, sent, printed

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
local frames = dofile("tests/frames.lua")

-- Stands in for the game's settings screen and font.
local optionsPanel, settingsHidden
Settings = {
	RegisterCanvasLayoutCategory = function(panel, name)
		assert(name == "Class Announcements" and not panel:IsShown())
		return panel
	end,
	RegisterAddOnCategory = function(panel) optionsPanel = panel end,
}
SettingsPanel = {}
function HideUIPanel(panel) settingsHidden = panel == SettingsPanel end
SlashCmdList = {}
local inCombat = false
function InCombatLockdown() return inCombat end
local currentFont = "Fonts\\FRIZQT__.TTF"
GameFontNormal = { GetFont = function() return currentFont, 12, "" end }

local ns = {}
for _, file in ipairs({ "ClassAnnouncements.lua", "Options.lua" }) do
	assert(loadfile(file))("ClassAnnouncements", ns)
end
local eventFrame
for _, object in ipairs(frames.all) do
	if object.events then eventFrame = object end
end
local registered = eventFrame.events
local function onEvent(...) eventFrame.scripts.OnEvent(eventFrame, ...) end

onEvent("ADDON_LOADED", "SomeOtherAddon")
assert(not optionsPanel and registered.ADDON_LOADED, "waits for its own saved settings")
ClassAnnouncementsDB = { magePolymorph = false } -- saved in an earlier session
onEvent("ADDON_LOADED", "ClassAnnouncements")
assert(optionsPanel and not registered.ADDON_LOADED)
assert(registered.UNIT_SPELLCAST_SENT == "player" and registered.UNIT_SPELLCAST_SUCCEEDED == "player")

local realPrint = print
local function start(spellID, target, castGUID)
	onEvent("UNIT_SPELLCAST_SENT", "player", target, castGUID or "Cast-1", spellID)
end
local function cast(spellID, group, castGUID)
	state, sent, printed = group, {}, 0
	print = function() printed = printed + 1 end
	onEvent("UNIT_SPELLCAST_SUCCEEDED", "player", castGUID or "Cast-1", spellID)
	print = realPrint
end
local count = 0
local function expect(name, message, notices)
	assert(sent[1] == message and #sent == (message and 1 or 0) and printed == (notices or 0), name)
	count = count + 1
end

-- The options window.
assert(not ClassAnnouncementsOptions, "the window is only made when it is opened")
inCombat = true
SlashCmdList.CLASSANNOUNCEMENTS("")
inCombat = false
assert(SLASH_CLASSANNOUNCEMENTS1 == "/classannouncements" and ClassAnnouncementsOptions:IsShown(), "slash command")
assert(UISpecialFrames[1] == "ClassAnnouncementsOptions", "Escape closes the window")
local portals, polymorph = frames.withText("Portals"), frames.withText("Polymorph")
local function looksOn(row) return row.knob.points[1][1] == "RIGHT" end
assert(looksOn(portals) and not looksOn(polymorph), "the window shows the saved choices")

start(118, "First")
cast(118, { party = true })
expect("saved choice is kept", nil)
polymorph:Click()
assert(looksOn(polymorph) and ClassAnnouncementsDB.magePolymorph == true)
cast(118, { party = true })
expect("a silenced cast's target is forgotten", "PARTY: Polymorph cast!")
portals:Click()
assert(not looksOn(portals) and ClassAnnouncementsDB.magePortals == false)
cast(10059, { party = true })
expect("portals off", nil)
cast(10059, { party = true, blocked = true })
expect("portals off, chat blocked", nil)
start(118, "First")
cast(118, { party = true })
expect("portals off leaves polymorph on", "PARTY: Polymorph cast on First!")
frames.withText("Restore defaults"):Click()
assert(looksOn(portals) and looksOn(polymorph) and ClassAnnouncementsDB.magePortals == true, "restore defaults")

-- It follows the game's font and EllesmereUI's accent color, also when they change.
assert(portals.name.font == currentFont and portals.track.color[1] == 0.86, "looks right without EllesmereUI")
ClassAnnouncementsOptions:Hide()
currentFont, EllesmereUI = "Naowh.ttf", { ELLESMERE_GREEN = { r = 0.1, g = 0.8, b = 0.6 } }
frames.withText("Open Class Announcements"):Click()
assert(ClassAnnouncementsOptions:IsShown() and settingsHidden, "the button in the game's settings")
assert(portals.name.font == "Naowh.ttf" and portals.track.color[1] == 0.1, "font and accent color")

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
