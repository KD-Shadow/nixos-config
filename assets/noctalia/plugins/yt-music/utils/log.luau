local XDG_CACHE = noctalia.getenv("XDG_CACHE_HOME")
local DEBUG_LOG_PATH = noctalia.expandPath(XDG_CACHE and XDG_CACHE ~= "" and XDG_CACHE or "~/.cache")
	.. "/yt-music/debug.log"

local function debug_enabled()
	return noctalia.getConfig("debug_logging") == true
end

-- The host gives every Luau callback a hard CPU budget. Rewriting the whole
-- debug log on each log() call spent that budget inside readFile/writeFile and
-- truncated the rest of the callback (including IPC handlers). Buffer lines in
-- memory and append them in one short shell command from the service update
-- tick instead. Luau never touches the big file, and a refused spawn keeps the
-- batch queued for the next tick.
local MAX_BYTES = 512 * 1024
local TRIM_TO = 128 * 1024
local BATCH_LIMIT = 128

local pending = {}
local flush_scheduled = false

local function shell_quote(value)
	local s = tostring(value)
	return "'" .. s:gsub("'", "'\\''") .. "'"
end

local function append_command(lines)
	local path = shell_quote(DEBUG_LOG_PATH)
	local cmd = "printf '%s\\n'"
	for _, line in ipairs(lines) do
		cmd = cmd .. " " .. shell_quote(line)
	end
	cmd = cmd .. " >> " .. path
	-- Keep the same bound as the old in-Luau trimmer, but do the byte counting
	-- and tail in the shell so no large string ever enters the Luau VM.
	cmd = cmd
		.. '; size=$(wc -c < '
		.. path
		.. ' 2>/dev/null || echo 0); case "${size:-0}" in *[!0-9]*) size=0 ;; esac;'
		.. ' if [ "$size" -gt '
		.. MAX_BYTES
		.. ' ]; then tmp='
		.. shell_quote(DEBUG_LOG_PATH .. ".trim")
		.. '; tail -c '
		.. TRIM_TO
		.. ' '
		.. path
		.. ' > "$tmp" && mv "$tmp" '
		.. path
		.. '; fi'
	return cmd
end

local function flush()
	if flush_scheduled or #pending == 0 then
		return
	end

	local batch = {}
	for _ = 1, math.min(#pending, BATCH_LIMIT) do
		table.insert(batch, table.remove(pending, 1))
	end

	flush_scheduled = true
	if noctalia.runAsync(append_command(batch), function()
		flush_scheduled = false
		if #pending > 0 then
			flush()
		end
	end) then
		return
	end

	-- No async slot free: restore the batch at the front, in order.
	for i = #batch, 1, -1 do
		table.insert(pending, 1, batch[i])
	end
	flush_scheduled = false
end

local function log(tag, msg)
	if not debug_enabled() then
		return
	end
	local line = "[" .. tag .. "] " .. msg
	print(line)
	table.insert(pending, line)
	-- A full batch is worth an early flush, but never hold up the caller for it.
	if #pending >= BATCH_LIMIT then
		flush()
	end
end

-- Called from the service update tick (and onStop) so buffered lines reach
-- debug.log without any readFile/writeFile work in script callbacks.
local function flush_all()
	flush()
end

-- Binds a fixed "ytm/<module>" (or "ytapi/<module>") tag so every log
-- line names its origin and layer in the plugin.
local function module(...)
	local parts = { ... }
	local tag = table.concat(parts, "/")
	return function(msg)
		log(tag, msg)
	end
end

return {
	log = log,
	module = module,
	flush = flush_all,
	debug_enabled = debug_enabled,
	DEBUG_LOG_PATH = DEBUG_LOG_PATH,
}
