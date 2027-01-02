-- Runs the addon against a stand-in for the game's API: lua5.1 tests/run.lua
local SECRET = {}
local state, sent, printed

LE_PARTY_CATEGORY_INSTANCE = 2
function issecretvalue(value) return value == SECRET end
UNKNOWNOBJECT = "Unknown"
function UnitClass() return "Magier", "MAGE" end
local currentTarget
function UnitName(unit) assert(unit == "target"); return currentTarget end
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
assert(registered.UNIT_SPELLCAST_START == "player")

local realPrint = print
local function start(spellID, target, castGUID)
	onEvent("UNIT_SPELLCAST_SENT", "player", target, castGUID or "Cast-1", spellID)
end
local function fire(event, spellID, group, castGUID)
	state, sent, printed = group, {}, 0
	print = function() printed = printed + 1 end
	onEvent(event, "player", castGUID or "Cast-1", spellID)
	print = realPrint
end
local function begin(...) fire("UNIT_SPELLCAST_START", ...) end
local function cast(...) fire("UNIT_SPELLCAST_SUCCEEDED", ...) end
local count = 0
local function expect(name, message, notices)
	message = message or nil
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
frames.withText("Restore this page"):Click()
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
start(2139, "Defias Pillager")
cast(2139, { party = true })
expect("counterspell", "PARTY: Counterspell cast on Defias Pillager!")
start(2139, SECRET)
cast(2139, { party = true })
expect("counterspell, hidden target name", "PARTY: Counterspell cast!")
local counterspell = frames.withText("Counterspell")
counterspell:Click()
cast(2139, { party = true })
expect("counterspell turned off", nil)
counterspell:Click()
-- The page is the window without its header (112) and footer (60); the hint at the bottom needs 40.
assert(counterspell.height - counterspell.points[1][5] + 40 <= ClassAnnouncementsOptions.height - 112 - 60, "three spells fit on a page")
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


-- Warlock: both are announced when the cast finishes.
currentTarget = "Thrall"
start(698, "")
begin(698, { raid = true })
expect("the summon waits for its portal", nil)
currentTarget = "Someone Else"
cast(698, { raid = true })
expect("summon", "RAID: Summoning Thrall! Please help click the portal.")
currentTarget = SECRET
start(698, "")
cast(698, { party = true })
expect("summon, hidden name", "PARTY: Summoning! Please help click the portal.")
for _, spellID in ipairs({ 20707, 20762, 20763, 20764, 20765 }) do
	start(spellID, "Thrall")
	cast(spellID, { raid = true })
	expect("soulstone " .. spellID, "RAID: Soulstone is on Thrall!")
end
cast(20707, { raid = true })
expect("soulstone without a name", "RAID: Soulstone used!")
cast(693, { raid = true })
expect("making a soulstone is not using it", nil)

-- Resurrections are announced once, when the cast starts.
local unnamed = {
	Resurrection = { 2006, 2010, 10880, 10881, 20770 }, Redemption = { 7328, 10322, 10324, 20772, 20773 },
	["Ancestral Spirit"] = { 2008, 20609, 20610, 20776, 20777 }, Revive = { 437138, 1237948, 1237949, 1237950, 1237951 },
	Rebirth = { 20484, 20739, 20742, 20747, 20748 },
}
for spell, ranks in pairs(unnamed) do
	for _, spellID in ipairs(ranks) do
		start(spellID, "Jaina")
		begin(spellID, { party = true })
		expect(spell .. spellID, "PARTY: " .. (spell == "Rebirth" and "Rebirth on" or "Resurrecting") .. " Jaina!")
		cast(spellID, { party = true })
		expect(spell .. " is not announced twice", nil)
	end
	start(ranks[1], "Unknown")
	begin(ranks[1], { party = true })
	expect(spell .. " without a name", "PARTY: Casting " .. spell .. "!")
end

-- The player's own messages.
local polymorphRow, portalRow = polymorph, portals
local function polymorphOn(target)
	start(118, target)
	cast(118, { party = true })
end
polymorphRow.editor:Type("Sheep: {target} 100% {Target} {city} ||")
assert(ClassAnnouncementsDB.messages.magePolymorph, "saves while typing")
assert(polymorphRow.preview.text == "Your group sees: Sheep: Defias Pillager 100% Defias Pillager {city} ||", "preview")
polymorphOn("50%1 Off")
expect("own message", "PARTY: Sheep: 50%1 Off 100% 50%1 Off {city} ||")
polymorphOn(SECRET)
expect("own message, hidden name", "PARTY: Sheep: my target 100% my target {city} ||")
portalRow.editor:Type("{city}, all aboard")
cast(11417, { party = true })
expect("own portal message", "PARTY: Orgrimmar, all aboard")
polymorphRow.editor:Type("  ")
polymorphOn("First")
expect("an empty message is the original", "PARTY: Polymorph cast on First!")
polymorphRow.editor:Enter()
assert(polymorphRow.editor.text == "Polymorph cast on {target}!", "the emptied box shows the original")
polymorphRow.editor:Type(("\195\169"):rep(95) .. "{target}")
polymorphOn(("\195\169"):rep(60))
assert(#sent[1] == #"PARTY: " + 254 and sent[1]:sub(-2) == "\195\169", "a long message is cut between letters")

-- Where to announce.
local pages = { party = "Only in a party", raid = "Only in a raid" }
local function expectWhere(name, party, raid)
	local message = ": Orgrimmar, all aboard"
	cast(11417, { party = true })
	expect(name .. ", in a party", party and "PARTY" .. message)
	cast(11417, { raid = true })
	expect(name .. ", in a raid", raid and "RAID" .. message)
	cast(11417, { instance = true })
	expect(name .. ", in an instance party", party and "INSTANCE_CHAT" .. message)
	cast(11417, { instance = true, raid = true })
	expect(name .. ", in an instance raid", raid and "INSTANCE_CHAT" .. message)
end
expectWhere("no choice yet", true, true)
frames.withText(pages.party):Click()
assert(ClassAnnouncementsDB.where == "party")
expectWhere("party", true, false)
frames.withText(pages.raid):Click()
expectWhere("raid", false, true)
frames.withText("Restore this page"):Click()
assert(ClassAnnouncementsDB.where == "raid" and not ClassAnnouncementsDB.messages.magePortals, "restores only the open page")
assert(portalRow.editor.text == "Portal to {city} is open!")
portalRow.editor:Type("{city}, all aboard")
frames.withText("Where to announce"):Click()
frames.withText("Restore this page"):Click()
assert(ClassAnnouncementsDB.messages.magePortals, "other pages keep their messages")
expectWhere("restored", true, true)

print(count .. " checks passed")
