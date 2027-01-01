-- The options window. Its look follows EllesmereUI, drawn here with this addon's own code and
-- images, so it looks the same for players who don't have EllesmereUI.

local ADDON_NAME, ns = ...

local WIDTH, HEIGHT = 820, 460
local SIDEBAR_WIDTH, HEADER_HEIGHT, FOOTER_HEIGHT = 200, 112, 60
local PADDING, NAV_HEIGHT, SECTION_HEIGHT, ROW_HEIGHT, CHOICE_HEIGHT = 32, 40, 40, 98, 58
local TEXTURES = "Interface\\AddOns\\" .. ADDON_NAME .. "\\textures\\"

local BRONZE = { r = 0.86, g = 0.65, b = 0.50 }
local BLUE = { r = 0.16, g = 0.50, b = 0.66 }

-- EllesmereUI's accent color when it is installed, so a theme picked there shows here too.
local function accentColor()
	local accent = EllesmereUI and EllesmereUI.ELLESMERE_GREEN
	if accent and accent.r and accent.g and accent.b then
		return accent
	end
	return BRONZE
end

local function isBronze(color)
	return math.abs(color.r - BRONZE.r) < 0.02 and math.abs(color.g - BRONZE.g) < 0.02 and math.abs(color.b - BRONZE.b) < 0.02
end

-- The font the player's game text is set to, including one that a UI addon put there.
local function gameFont()
	return GameFontNormal:GetFont() or STANDARD_TEXT_FONT
end

local window
local texts, accentPainters, rows, pages, navButtons = {}, {}, {}, {}, {}
local shownPage

local function addText(parent, size, alpha)
	local text = parent:CreateFontString(nil, "OVERLAY")
	text:SetFont(gameFont(), size, "")
	text:SetTextColor(1, 1, 1, alpha)
	text:SetJustifyH("LEFT")
	texts[text] = size
	return text
end

local function addColor(parent, layer, r, g, b, a)
	local texture = parent:CreateTexture(nil, layer)
	texture:SetColorTexture(r, g, b, a)
	return texture
end

-- Runs now and each time the window opens, because the accent color can change in between.
local function onAccent(paint)
	accentPainters[#accentPainters + 1] = paint
end

local function addBorder(frame, alpha)
	local lines = {}
	for i = 1, 4 do
		lines[i] = addColor(frame, "BORDER", 1, 1, 1, alpha)
	end
	local top, bottom, left, right = lines[1], lines[2], lines[3], lines[4]
	top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	top:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, -1)
	bottom:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, 1)
	bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
	left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	left:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", 1, 0)
	right:SetPoint("TOPLEFT", frame, "TOPRIGHT", -1, 0)
	right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
	return lines
end

-- A thin accent line across the window at the given distance from its top.
local function addAccentLine(left, right, y, alpha)
	local line = window:CreateTexture(nil, "BORDER")
	line:SetPoint("TOPLEFT", window, "TOPLEFT", left, -y)
	line:SetPoint("BOTTOMRIGHT", window, "TOPLEFT", right, -y - 1)
	onAccent(function(color)
		line:SetColorTexture(color.r, color.g, color.b, alpha)
	end)
end

local function paintRow(row)
	local on, color = ns.IsOn(row.option), accentColor()
	row.knob:ClearAllPoints()
	if on then
		row.track:SetVertexColor(color.r, color.g, color.b, 0.75)
		row.knob:SetPoint("RIGHT", row.track, "RIGHT", -2, 0)
		row.knob:SetVertexColor(1, 1, 1, 1)
	else
		row.track:SetVertexColor(0.27, 0.27, 0.27, 0.65)
		row.knob:SetPoint("LEFT", row.track, "LEFT", 2, 0)
		row.knob:SetVertexColor(1, 1, 1, 0.5)
	end
	row.name:SetTextColor(1, 1, 1, on and 1 or 0.5)
	row.editor:SetTextColor(1, 1, 1, on and 0.85 or 0.4)
	row.preview:SetTextColor(1, 1, 1, on and 0.5 or 0.25)
	row.preview:SetText("Your group sees: " .. ns.BuildMessage(row.option, row.option.sample))
end

-- Puts the saved text, or the original one, in the row's text box.
local function loadMessage(row)
	row.editor:SetText(ns.CustomMessage(row.option) or row.option.message)
	row.editor:SetCursorPosition(0)
end

-- Where the player writes their own message. It saves while they type.
local function addEditor(row)
	local editor = CreateFrame("EditBox", nil, row)
	editor:SetSize(WIDTH - SIDEBAR_WIDTH - PADDING * 2 - 96, 26)
	editor:SetPoint("TOPLEFT", row, "TOPLEFT", 16, -36)
	editor:SetFont(gameFont(), 12, "")
	texts[editor] = 12
	editor:SetAutoFocus(false)
	editor:SetMaxBytes(201) -- leaves room for a long name in the game's 255
	editor:SetTextInsets(8, 8, 0, 0)
	addColor(editor, "BACKGROUND", 0, 0, 0, 0.3):SetAllPoints(editor)
	local border = addBorder(editor, 0.15)
	local function paintBorder(alpha)
		for _, line in ipairs(border) do
			line:SetColorTexture(1, 1, 1, alpha)
		end
	end
	editor:SetScript("OnTextChanged", function(self, byPlayer)
		if byPlayer then
			ns.SetCustomMessage(row.option, self:GetText())
			paintRow(row)
		end
	end)
	editor:SetScript("OnEnterPressed", editor.ClearFocus)
	editor:SetScript("OnEscapePressed", editor.ClearFocus)
	editor:SetScript("OnEditFocusGained", function() paintBorder(0.4) end)
	editor:SetScript("OnEditFocusLost", function()
		paintBorder(0.15)
		loadMessage(row) -- an emptied box goes back to the original message
	end)
	return editor
end

local function addRowFrame(page, index, height)
	local row = CreateFrame("Button", nil, page)
	row:SetSize(WIDTH - SIDEBAR_WIDTH - PADDING * 2, height)
	row:SetPoint("TOPLEFT", page, "TOPLEFT", PADDING, -SECTION_HEIGHT - (index - 1) * height)
	addColor(row, "BACKGROUND", 0, 0, 0, index % 2 == 1 and 0.1 or 0.2):SetAllPoints(row)
	local hover = addColor(row, "BORDER", 1, 1, 1, 0.03)
	hover:SetAllPoints(row)
	hover:Hide()
	row:SetScript("OnEnter", function() hover:Show() end)
	row:SetScript("OnLeave", function() hover:Hide() end)
	row.name = addText(row, 14, 1)
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 16, -13)
	return row
end

local function addRow(page, option, index)
	local row = addRowFrame(page, index, ROW_HEIGHT)
	row.page, row.option, row.paint = page, option, paintRow
	row.name:SetText(option.name)
	row.editor = addEditor(row)
	row.preview = addText(row, 12, 0.5)
	row.preview:SetPoint("TOPLEFT", row, "TOPLEFT", 16, -72)
	row.preview:SetSize(WIDTH - SIDEBAR_WIDTH - PADDING * 2 - 32, 14)
	row.preview:SetWordWrap(false)

	row.track = row:CreateTexture(nil, "ARTWORK")
	row.track:SetTexture(TEXTURES .. "track.tga")
	row.track:SetSize(40, 20)
	row.track:SetPoint("RIGHT", row, "RIGHT", -16, 0)
	row.knob = row:CreateTexture(nil, "OVERLAY")
	row.knob:SetTexture(TEXTURES .. "knob.tga")
	row.knob:SetSize(16, 16)

	row:SetScript("OnClick", function()
		ns.settings[option.key] = not ns.IsOn(option)
		paintRow(row)
	end)
	function row.restore()
		ns.settings[option.key] = true
		ns.SetCustomMessage(option, option.message)
		loadMessage(row)
		paintRow(row)
	end
	loadMessage(row)
	rows[#rows + 1] = row
end

local CHOICES = {
	{ name = "Party and raid", hint = "Announce in every group." },
	{ where = "party", name = "Only in a party", hint = "Stay quiet in raids." },
	{ where = "raid", name = "Only in a raid", hint = "Stay quiet in parties." },
}

local function paintChoice(row)
	local color = accentColor()
	local picked = ns.settings.where == row.choice.where
	row.name:SetTextColor(1, 1, 1, picked and 1 or 0.5)
	row.ring:SetVertexColor(0.27, 0.27, 0.27, 0.9)
	row.dot:SetVertexColor(color.r, color.g, color.b, 1)
	row.dot:SetShown(picked)
end

local function pick(where)
	ns.settings.where = where
	for _, row in ipairs(rows) do
		if row.choice then
			paintChoice(row)
		end
	end
end

local function addChoice(page, choice, index)
	local row = addRowFrame(page, index, CHOICE_HEIGHT)
	row.page, row.choice, row.paint = page, choice, paintChoice
	row.name:SetText(choice.name)
	local hint = addText(row, 12, 0.5)
	hint:SetPoint("TOPLEFT", row, "TOPLEFT", 16, -33)
	hint:SetText(choice.hint)
	row.ring = row:CreateTexture(nil, "ARTWORK")
	row.ring:SetTexture(TEXTURES .. "knob.tga")
	row.ring:SetSize(20, 20)
	row.ring:SetPoint("RIGHT", row, "RIGHT", -16, 0)
	row.dot = row:CreateTexture(nil, "OVERLAY")
	row.dot:SetTexture(TEXTURES .. "knob.tga")
	row.dot:SetSize(10, 10)
	row.dot:SetPoint("CENTER", row.ring, "CENTER", 0, 0)
	row:SetScript("OnClick", function() pick(choice.where) end)
	function row.restore() pick(nil) end
	rows[#rows + 1] = row
end

local function showPage(index)
	shownPage = pages[index]
	for i, page in ipairs(pages) do
		page:SetShown(i == index)
		navButtons[i].selected:SetShown(i == index)
		navButtons[i].label:SetTextColor(1, 1, 1, i == index and 1 or 0.53)
	end
end

-- One entry in the sidebar and the empty page it opens.
local function addPage(name, heading, index)
	local page = CreateFrame("Frame", nil, window)
	page:SetPoint("TOPLEFT", window, "TOPLEFT", SIDEBAR_WIDTH, -HEADER_HEIGHT)
	page:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", 0, FOOTER_HEIGHT)
	pages[index] = page
	local section = addText(page, 12, 0.41)
	section:SetPoint("BOTTOMLEFT", page, "TOPLEFT", PADDING, -SECTION_HEIGHT + 8)
	section:SetText(heading)

	local button = CreateFrame("Button", nil, window)
	button:SetSize(SIDEBAR_WIDTH - 1, NAV_HEIGHT)
	button:SetPoint("TOPLEFT", window, "TOPLEFT", 1, -HEADER_HEIGHT - 12 - (index - 1) * NAV_HEIGHT)
	button.label = addText(button, 14, 1)
	button.label:SetPoint("LEFT", button, "LEFT", 24, 0)
	button.label:SetText(name)
	button.selected = CreateFrame("Frame", nil, button)
	button.selected:SetAllPoints(button)
	local glow = button.selected:CreateTexture(nil, "BACKGROUND")
	glow:SetAllPoints(button.selected)
	glow:SetColorTexture(1, 1, 1, 1)
	local bar = button.selected:CreateTexture(nil, "ARTWORK")
	bar:SetPoint("TOPLEFT", button.selected, "TOPLEFT", 0, 0)
	bar:SetPoint("BOTTOMRIGHT", button.selected, "BOTTOMLEFT", 3, 0)
	onAccent(function(color)
		bar:SetColorTexture(color.r, color.g, color.b, 1)
		glow:SetGradient("HORIZONTAL", CreateColor(color.r, color.g, color.b, 0.15), CreateColor(color.r, color.g, color.b, 0))
	end)
	button:SetScript("OnClick", function() showPage(index) end)
	navButtons[index] = button
	return page
end

local function addPages()
	local first = addPage("Where to announce", "WHERE TO ANNOUNCE", 1)
	for i, choice in ipairs(CHOICES) do
		addChoice(first, choice, i)
	end

	-- Opens on the player's own class when it has a page.
	local start = 1
	local _, playerClass = UnitClass("player")
	for i, group in ipairs(ns.OPTIONS) do
		local page = addPage(group.class, group.class:upper() .. " SPELLS", i + 1)
		for j, option in ipairs(group) do
			addRow(page, option, j)
		end
		if group.class:upper() == playerClass then
			start = i + 1
		end
		local hint = addText(page, 12, 0.41)
		hint:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", PADDING + 16, 14)
		hint:SetText((group.class == "Mage" and "{city} is where the portal goes. " or "")
			.. "{target} is who you cast it on.")
	end
	showPage(start)
end

local function addCloseButton()
	local close = CreateFrame("Button", nil, window)
	close:SetSize(26, 26)
	close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -12, -12)
	addBorder(close, 0.15)
	local cross = close:CreateTexture(nil, "ARTWORK")
	cross:SetTexture(TEXTURES .. "close.tga")
	cross:SetSize(12, 12)
	cross:SetPoint("CENTER", close, "CENTER", 0, 0)
	cross:SetVertexColor(1, 1, 1, 0.6)
	close:SetScript("OnEnter", function() cross:SetVertexColor(1, 1, 1, 1) end)
	close:SetScript("OnLeave", function() cross:SetVertexColor(1, 1, 1, 0.6) end)
	close:SetScript("OnClick", function() window:Hide() end)
end

local function addRestoreButton()
	local button = CreateFrame("Button", nil, window)
	button:SetSize(150, 30)
	button:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PADDING, 15)
	addColor(button, "BACKGROUND", 0.09, 0.08, 0.07, 0.6):SetAllPoints(button)
	addBorder(button, 0.3)
	local label = addText(button, 12, 0.55)
	label:SetPoint("CENTER", button, "CENTER", 0, 0)
	label:SetText("Restore this page")
	button:SetScript("OnEnter", function() label:SetTextColor(1, 1, 1, 0.8) end)
	button:SetScript("OnLeave", function() label:SetTextColor(1, 1, 1, 0.55) end)
	button:SetScript("OnClick", function()
		for _, row in ipairs(rows) do
			if row.page == shownPage then
				row.restore()
			end
		end
	end)
end

-- Fonts and colors follow the game's and EllesmereUI's settings, which can change at any time.
local function refresh()
	local font, color = gameFont(), accentColor()
	for text, size in pairs(texts) do
		text:SetFont(font, size, "")
	end
	for _, paint in ipairs(accentPainters) do
		paint(color)
	end
	for _, row in ipairs(rows) do
		row.paint(row)
	end
end

local function createWindow()
	window = CreateFrame("Frame", "ClassAnnouncementsOptions", UIParent)
	window:Hide()
	window:SetSize(WIDTH, HEIGHT)
	window:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	window:SetFrameStrata("DIALOG")
	window:SetToplevel(true)
	window:SetClampedToScreen(true)
	window:EnableMouse(true)
	window:SetMovable(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", window.StopMovingOrSizing)
	window:SetScript("OnShow", refresh)
	-- Lets the Escape key close it.
	UISpecialFrames[#UISpecialFrames + 1] = "ClassAnnouncementsOptions"

	addColor(window, "BACKGROUND", 0.095, 0.088, 0.080, 0.97):SetAllPoints(window)
	addBorder(window, 0.12)
	local divider = addColor(window, "BORDER", 1, 1, 1, 0.12)
	divider:SetPoint("TOPLEFT", window, "TOPLEFT", SIDEBAR_WIDTH, 0)
	divider:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", SIDEBAR_WIDTH + 1, 0)

	-- EllesmereUI's Forever theme has a blue glow over the header line; other themes use the accent.
	local headerGlow = addColor(window, "ARTWORK", 1, 1, 1, 1)
	headerGlow:SetPoint("TOPLEFT", window, "TOPLEFT", SIDEBAR_WIDTH + 1, -HEADER_HEIGHT + 70)
	headerGlow:SetPoint("BOTTOMRIGHT", window, "TOPRIGHT", -1, -HEADER_HEIGHT)
	onAccent(function(accent)
		local glow = isBronze(accent) and BLUE or accent
		headerGlow:SetGradient("VERTICAL", CreateColor(glow.r, glow.g, glow.b, 0.3), CreateColor(glow.r, glow.g, glow.b, 0))
	end)
	addAccentLine(SIDEBAR_WIDTH + 1, WIDTH - 1, HEADER_HEIGHT, 0.8)
	addAccentLine(1, SIDEBAR_WIDTH, HEADER_HEIGHT, 0.4)
	addAccentLine(SIDEBAR_WIDTH + 1, WIDTH - 1, HEIGHT - FOOTER_HEIGHT, 0.4)

	local logo = window:CreateTexture(nil, "ARTWORK")
	logo:SetTexture(TEXTURES .. "logo.tga")
	logo:SetSize(36, 36)
	logo:SetPoint("TOPLEFT", window, "TOPLEFT", 24, -38)
	local brand = addText(window, 13, 1)
	brand:SetPoint("LEFT", logo, "RIGHT", 10, 0)
	brand:SetText("Class\nAnnouncements")
	onAccent(function(color) brand:SetTextColor(color.r, color.g, color.b, 1) end)

	local title = addText(window, 28, 1)
	title:SetPoint("TOPLEFT", window, "TOPLEFT", SIDEBAR_WIDTH + PADDING, -28)
	title:SetText(ns.TITLE)
	local description = addText(window, 13, 0.53)
	description:SetPoint("TOPLEFT", window, "TOPLEFT", SIDEBAR_WIDTH + PADDING + 1, -68)
	description:SetText("Choose what your group is told about, and write it your way.")

	addCloseButton()
	addRestoreButton()
	addPages()
end

function ns.OpenOptions()
	if not window then
		createWindow()
	end
	window:Show()
end

-- The entry in the game's own Options > AddOns, with a button that opens the window.
function ns.RegisterOptions()
	local panel = CreateFrame("Frame")
	panel:Hide()
	local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	button:SetSize(240, 30)
	button:SetPoint("CENTER", panel, "CENTER", 0, 0)
	button:SetText("Open " .. ns.TITLE)
	button:SetScript("OnClick", function()
		-- Addons can't close the game's settings during combat; the window then opens over them.
		if not InCombatLockdown() then
			HideUIPanel(SettingsPanel)
		end
		ns.OpenOptions()
	end)
	Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, ns.TITLE))

	SLASH_CLASSANNOUNCEMENTS1 = "/classannouncements"
	SlashCmdList.CLASSANNOUNCEMENTS = ns.OpenOptions
end
