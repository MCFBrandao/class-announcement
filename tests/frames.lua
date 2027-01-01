-- A stand-in for the game's frames. It has only the methods that the addon uses, so a
-- misspelled one fails, and it remembers what was set, so tests can look at and click things.
local methods, all = {}, {}

local function create(kind, name, parent, template)
	local object = setmetatable({
		kind = kind, name = name, parent = parent, template = template, points = {}, scripts = {}, shown = true, index = #all + 1,
	}, { __index = methods })
	all[#all + 1] = object
	if name then _G[name] = object end
	return object
end

for _, name in ipairs({ "SetFrameStrata", "SetToplevel", "SetClampedToScreen", "EnableMouse", "SetMovable",
	"RegisterForDrag", "StartMoving", "StopMovingOrSizing", "SetJustifyH", "SetWordWrap",
	"SetAutoFocus", "SetMaxBytes", "SetTextInsets", "SetCursorPosition" }) do
	methods[name] = function() end
end
function methods:CreateTexture(name, layer) local t = create("Texture", name, self); t.layer = layer; return t end
function methods:CreateFontString(name, layer) local t = create("FontString", name, self); t.layer = layer; return t end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:ClearAllPoints() self.points = {} end
function methods:SetPoint(point, relative, relativePoint, x, y)
	assert(type(relative) == "table" and type(relativePoint) == "string" and type(x) == "number" and type(y) == "number")
	self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
end
function methods:SetAllPoints(other)
	self.points = { { "TOPLEFT", other, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", other, "BOTTOMRIGHT", 0, 0 } }
end
function methods:SetColorTexture(r, g, b, a) self.color, self.gradient = { r, g, b, a }, nil end
function methods:SetVertexColor(r, g, b, a) self.color = { r, g, b, a } end
function methods:SetGradient(orientation, from, to) self.gradient = { orientation, from, to } end
function methods:SetTexture(path) self.texture = path end
function methods:SetFont(path, size, flags) assert(path and size and flags); self.font, self.fontSize = path, size end
function methods:SetText(text) assert(self.font or self.template); self.text = text end
function methods:GetText() return self.text end
function methods:ClearFocus() self.scripts.OnEditFocusLost(self) end
function methods:SetTextColor(r, g, b, a) self.color = { r, g, b, a } end
function methods:SetScript(event, handler) self.scripts[event] = handler end
function methods:IsShown() return self.shown end
function methods:Show() if not self.shown then self.shown = true; if self.scripts.OnShow then self.scripts.OnShow(self) end end end
function methods:Hide() self.shown = false end
function methods:SetShown(shown) if shown then self:Show() else self:Hide() end end
-- What a player does in a text box: type over what is there, then press Enter.
function methods:Type(text) self.text = text; self.scripts.OnTextChanged(self, true) end
function methods:Enter() self.scripts.OnEnterPressed(self) end
function methods:Click() self.scripts.OnClick(self) end
-- Events, for the addon's own frame.
function methods:RegisterEvent(event) self.events = self.events or {}; self.events[event] = true end
function methods:RegisterUnitEvent(event, unit) self.events = self.events or {}; self.events[event] = unit end
function methods:UnregisterEvent(event) self.events[event] = nil end

CreateFrame = create
UIParent = create("Frame", "UIParent")
function CreateColor(r, g, b, a) return { r, g, b, a } end
UISpecialFrames = {}

local frames = { all = all }
-- The button (or other parent) that holds this text.
function frames.withText(text)
	for _, object in ipairs(all) do
		if object.text == text then return object.kind == "FontString" and object.parent or object end
	end
	error("nothing shows the text: " .. text)
end
return frames
