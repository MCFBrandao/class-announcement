-- Runs the addon against a stand-in for the game's API: lua5.1 tests/run.lua
local SECRET = {}
local state, sent, printed, onEvent, registered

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
		RegisterUnitEvent = function(_, event, unit) registered = event .. " " .. unit end,
		SetScript = function(_, _, handler) onEvent = handler end,
	}
end

dofile("PortalAnnouncement.lua")
assert(registered == "UNIT_SPELLCAST_SUCCEEDED player")

local realPrint = print
local function cast(spellID, group)
	state, sent, printed = group, {}, 0
	print = function() printed = printed + 1 end
	onEvent({}, "UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", spellID)
	print = realPrint
end
local count = 0
local function expect(name, message, notices)
	assert(sent[1] == message and #sent == (message and 1 or 0) and printed == (notices or 0), name)
	count = count + 1
end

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

print(count .. " checks passed")
