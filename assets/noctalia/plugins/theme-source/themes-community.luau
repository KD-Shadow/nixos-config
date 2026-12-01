--!nonstrict
-- Community palette picker: lists palettes from Noctalia's community catalog.

local BIN = "noctalia"
if not noctalia.commandExists(BIN) and noctalia.commandExists("noctalia-kwe") then
	BIN = "noctalia-kwe"
end

local PICKER = "sh4dow/theme-source:picker"
local stateHome = noctalia.getenv("XDG_STATE_HOME")
local catalogPath = (stateHome ~= nil and stateHome ~= "")
		and (stateHome .. "/noctalia/community-palettes/.catalog/palettes.json")
	or noctalia.expandPath("~/.local/state/noctalia/community-palettes/.catalog/palettes.json")

local query = ""
local busy = false

local function activeName()
	return noctalia.getSetting("theme.community_palette")
		or noctalia.getConfig("community_palette")
		or ""
end

local function loadThemes()
	local raw = noctalia.readFile(catalogPath)
	if type(raw) ~= "string" then
		return nil
	end

	local ok, data = pcall(noctalia.json.decode, raw)
	if not ok or type(data) ~= "table" then
		return nil
	end

	local themes = {}
	for _, entry in ipairs(data) do
		if type(entry) == "table" and type(entry.name) == "string" then
			local dark = type(entry.dark) == "table" and entry.dark or {}
			table.insert(themes, {
				name = entry.name,
				base = entry.base,
				color = dark.primary,
			})
		end
	end
	table.sort(themes, function(a, b)
		return a.name < b.name
	end)
	return themes
end

local render

local function applyPalette(name)
	if busy then
		return
	end
	busy = true
	render()

	noctalia.runAsync({ BIN, "msg", "color-scheme-set", "community", name }, function(result)
		busy = false
		if result == nil or result.exitCode ~= 0 then
			noctalia.notifyError("Theme source", "Could not apply " .. name)
			render()
			return
		end

		noctalia.notify("Theme source", "Community · " .. name)
		if noctalia.getConfig("apply_templates") then
			noctalia.runAsync({ BIN, "msg", "templates-apply" }, function(_) end)
		end
		panel.close()
	end)
end

render = function()
	local themes = loadThemes()
	local needle = query:lower()
	local active = activeName()
	local rows = {}

	if themes == nil then
		table.insert(rows, ui.label({
			text = "Community palette catalog is unavailable",
			color = "on_surface_variant",
		}))
	else
		for _, theme in ipairs(themes) do
			local haystack = theme.name:lower() .. " " .. tostring(theme.base or ""):lower()
			if needle == "" or haystack:find(needle, 1, true) ~= nil then
				local isActive = theme.name == active
				table.insert(rows, ui.button({
					key = "community:" .. theme.name,
					text = theme.name,
					glyph = isActive and "check" or "palette",
					variant = isActive and "primary" or "default",
					tooltip = theme.base or theme.color or "Community palette",
					enabled = not busy,
					onClick = function()
						applyPalette(theme.name)
					end,
				}))
			end
		end
	end

	if #rows == 0 then
		table.insert(rows, ui.label({
			text = "No matching palettes",
			color = "on_surface_variant",
		}))
	end

	panel.render(ui.column({ gap = 10, padding = 14, flexGrow = 1 }, {
		ui.row({ align = "center", gap = 8 }, {
			ui.button({ glyph = "chevron-left", controlSize = "sm", onClick = "back" }),
			ui.label({ text = "Community palettes", fontSize = 15, fontWeight = "bold", flexGrow = 1 }),
		}),
		ui.input({
			key = "theme-search",
			placeholder = "Search palettes",
			onChange = "onSearchChange",
		}),
		ui.scroll({ flexGrow = 1, gap = 6 }, rows),
	}))
end

function onOpen()
	query = ""
	busy = false
	render()
end

function onSearchChange(value)
	query = value or ""
	render()
end

function back()
	noctalia.togglePanel(PICKER)
end

render()
