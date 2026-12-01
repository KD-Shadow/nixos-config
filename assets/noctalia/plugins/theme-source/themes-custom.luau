--!nonstrict
-- Custom palette picker: lists ~/.config/noctalia/palettes/*.json.

local BIN = "noctalia"
if not noctalia.commandExists(BIN) and noctalia.commandExists("noctalia-kwe") then
	BIN = "noctalia-kwe"
end

local PICKER = "sh4dow/theme-source:picker"
local configHome = noctalia.getenv("XDG_CONFIG_HOME")
local paletteDir = (configHome ~= nil and configHome ~= "")
		and (configHome .. "/noctalia/palettes")
	or noctalia.expandPath("~/.config/noctalia/palettes")

local query = ""
local busy = false

local function activeName()
	return noctalia.getSetting("theme.custom_palette")
		or noctalia.getConfig("custom_palette")
		or ""
end

local function readMeta(filename, name)
	local raw = noctalia.readFile(paletteDir .. "/" .. filename)
	if type(raw) ~= "string" then
		return { name = name }
	end

	local ok, data = pcall(noctalia.json.decode, raw)
	if not ok or type(data) ~= "table" then
		return { name = name }
	end

	local dark = type(data.dark) == "table" and data.dark or {}
	local light = type(data.light) == "table" and data.light or {}
	return {
		name = name,
		base = data.base,
		color = dark.primary or light.primary,
	}
end

local function loadThemes()
	local themes = {}
	local files = noctalia.listDir(paletteDir) or {}
	for _, filename in ipairs(files) do
		if filename:match("%.json$") then
			local name = filename:gsub("%.json$", "")
			table.insert(themes, readMeta(filename, name))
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

	noctalia.runAsync({ BIN, "msg", "color-scheme-set", "custom", name }, function(result)
		busy = false
		if result == nil or result.exitCode ~= 0 then
			noctalia.notifyError("Theme source", "Could not apply " .. name)
			render()
			return
		end

		noctalia.notify("Theme source", "Custom · " .. name)
		if noctalia.getConfig("apply_templates") then
			noctalia.runAsync({ BIN, "msg", "templates-apply" }, function(_) end)
		end
		panel.close()
	end)
end

render = function()
	local needle = query:lower()
	local active = activeName()
	local rows = {}

	for _, theme in ipairs(loadThemes()) do
		if needle == "" or theme.name:lower():find(needle, 1, true) ~= nil then
			local isActive = theme.name == active
			table.insert(rows, ui.button({
				key = "custom:" .. theme.name,
				text = theme.name,
				glyph = isActive and "check" or "palette",
				variant = isActive and "primary" or "default",
				tooltip = theme.base or theme.color or "Custom palette",
				enabled = not busy,
				onClick = function()
					applyPalette(theme.name)
				end,
			}))
		end
	end

	if #rows == 0 then
		table.insert(rows, ui.label({
			text = "No custom palettes found",
			color = "on_surface_variant",
		}))
	end

	panel.render(ui.column({ gap = 10, padding = 14, flexGrow = 1 }, {
		ui.row({ align = "center", gap = 8 }, {
			ui.button({ glyph = "chevron-left", controlSize = "sm", onClick = "back" }),
			ui.label({ text = "Custom palettes", fontSize = 15, fontWeight = "bold", flexGrow = 1 }),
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
