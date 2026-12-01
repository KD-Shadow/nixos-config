--!nonstrict
-- Source picker: wallpaper opens the shell picker; custom/community open theme lists.

local BIN = "noctalia"
if not noctalia.commandExists(BIN) and noctalia.commandExists("noctalia-kwe") then
	BIN = "noctalia-kwe"
end

local CUSTOM_THEMES = "sh4dow/theme-source:themes-custom"
local COMMUNITY_THEMES = "sh4dow/theme-source:themes-community"

local current = noctalia.getSetting("theme.source") or "wallpaper"

local function paletteFor(source)
	if source == "wallpaper" then
		return noctalia.getConfig("wallpaper_scheme") or "m3-content"
	elseif source == "custom" then
		return noctalia.getConfig("custom_palette") or "AmoledBlack"
	elseif source == "community" then
		return noctalia.getConfig("community_palette") or "Lilac AMOLED"
	end
	return ""
end

local function render()
	local rows = {
		ui.label({ text = "Theme source", fontSize = 15, fontWeight = "bold", color = "primary" }),
		ui.button({
			text = "Wallpaper",
			glyph = "photo",
			width = 260,
			tooltip = "Open the wallpaper picker",
			onClick = "openWallpaper",
		}),
		ui.button({
			text = "Custom",
			glyph = "folder",
			width = 260,
			selected = current == "custom",
			tooltip = paletteFor("custom"),
			onClick = "openCustomThemes",
		}),
		ui.button({
			text = "Community",
			glyph = "world",
			width = 260,
			selected = current == "community",
			tooltip = paletteFor("community"),
			onClick = "openCommunityThemes",
		}),
		ui.label({
			text = "Active: " .. current .. " · " .. paletteFor(current),
			fontSize = 11,
			color = "on_surface_variant",
		}),
	}
	panel.render(ui.column({ gap = 8, padding = 16 }, rows))
end

function openWallpaper()
	panel.close()
	noctalia.runAsync({ BIN, "msg", "panel-toggle", "wallpaper" }, function(result)
		if result == nil or result.exitCode ~= 0 then
			noctalia.notifyError("Theme source", "Could not open the wallpaper picker")
		end
	end)
end

function openCustomThemes()
	noctalia.togglePanel(CUSTOM_THEMES)
end

function openCommunityThemes()
	noctalia.togglePanel(COMMUNITY_THEMES)
end

function onOpen()
	current = noctalia.getSetting("theme.source") or current
	render()
end

function onConfigChanged()
	current = noctalia.getSetting("theme.source") or current
	render()
end

render()
