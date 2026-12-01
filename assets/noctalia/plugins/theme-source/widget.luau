--!nonstrict
-- Icon-only bar widget: shows the active palette source in its tooltip.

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
	local source = noctalia.getSetting("theme.source") or "unknown"
	barWidget.setGlyph("palette")
	barWidget.setText("")
	barWidget.setTooltip({
		{ key = "Source", value = source },
		{ key = "Palette", value = paletteFor(source) },
	})
end

function update()
	render()
end

function onConfigChanged()
	render()
end

function onClick()
	noctalia.togglePanel("sh4dow/theme-source:picker")
end

noctalia.setUpdateInterval(5000)
render()
