-- Minimal OpenCode 2 session panel: list every session, open one in a
-- terminal, delete one (two-click confirm), or create a new one.

local state = noctalia.state.get("state") or {}
local confirm_id = nil
local last_sent_seq = 0
local render

local last_result = noctalia.state.get("result")
local last_result_seq = (type(last_result) == "table") and (tonumber(last_result.seq) or 0) or 0

local function next_seq()
    local seq = noctalia.nowMs()
    if seq <= last_sent_seq then seq = last_sent_seq + 1 end
    last_sent_seq = seq
    return seq
end

local function send_action(action, id)
    noctalia.state.set("action", {
        action = action,
        id = id or "",
        seq = next_seq(),
    })
end

local function status_text(st)
    if st.status == "online" then
        return "Connected to " .. (st.url or "OpenCode")
    end
    local err = st.error or ""
    if err ~= "" then return "Offline - " .. err end
    return "Offline - OpenCode service is not running"
end

local function open_session(id)
    if type(id) ~= "string" or not id:match("^[%w_%-]+$") then return end
    noctalia.runInTerminal("opencode --session " .. id)
    panel.close()
end

local function delete_click(id)
    if confirm_id == id then
        confirm_id = nil
        render()
        send_action("delete", id)
    else
        confirm_id = id
        render()
    end
end

render = function()
    local sessions = (type(state.sessions) == "table") and state.sessions or {}
    local rows = {}

    if #sessions == 0 then
        table.insert(rows, ui.label({ text = "No sessions yet", color = "outline_variant" }))
    end

    for _, s in ipairs(sessions) do
        local id = s.id
        local active = s.active == true
        local is_confirm = confirm_id == id
        local subtitle = s.directory or ""
        if active then
            subtitle = subtitle ~= "" and (subtitle .. "   -   running") or "running"
        end

        table.insert(rows, ui.column({
            key = "row-" .. id,
            gap = 5,
            padding = 10,
            fill = "surface_container_low",
            radius = 10,
        }, {
            ui.row({ gap = 8, align = "center" }, {
                ui.glyph({
                    name = active and "circle-filled" or "circle",
                    size = 10,
                    color = active and "primary" or "outline_variant",
                }),
                ui.label({
                    text = s.title or id,
                    fontWeight = "bold",
                    flexGrow = 1,
                    maxLines = 1,
                }),
                ui.button({
                    text = "Open",
                    glyph = "terminal",
                    glyphSize = 13,
                    controlSize = "sm",
                    variant = "ghost",
                    tooltip = "Open this session in a terminal",
                    onClick = function() open_session(id) end,
                }),
                ui.button({
                    text = is_confirm and "Sure?" or "Delete",
                    glyph = "trash",
                    glyphSize = 13,
                    controlSize = "sm",
                    variant = is_confirm and "destructive" or "ghost",
                    tooltip = is_confirm and "Click again to delete this session" or "Delete session",
                    onClick = function() delete_click(id) end,
                }),
            }),
            ui.label({
                text = subtitle,
                fontSize = 11,
                color = "outline_variant",
                maxLines = 1,
            }),
        }))
    end

    local status_color = state.status == "online" and "primary" or "error"
    local children = {
        ui.row({ gap = 8, align = "center" }, {
            ui.label({ text = "OpenCode sessions", fontSize = 16, fontWeight = "bold", flexGrow = 1 }),
            ui.button({
                text = "New",
                glyph = "plus",
                glyphSize = 14,
                controlSize = "sm",
                variant = "primary",
                tooltip = "Create and open a new session",
                onClick = function() send_action("new") end,
            }),
            ui.button({
                glyph = "refresh",
                glyphSize = 14,
                controlSize = "sm",
                tooltip = "Refresh the list",
                onClick = function() send_action("refresh") end,
            }),
            ui.button({
                glyph = "x",
                glyphSize = 14,
                controlSize = "sm",
                tooltip = "Close",
                onClick = function() panel.close() end,
            }),
        }),
        ui.row({ gap = 8, align = "center" }, {
            ui.label({ text = status_text(state), fontSize = 12, color = status_color, flexGrow = 1, maxLines = 1 }),
            ui.label({ text = tostring(state.total or 0) .. " sessions", fontSize = 12, color = "outline_variant" }),
        }),
    }

    if state.status ~= "online" then
        table.insert(children, ui.button({
            text = "Start OpenCode service",
            glyph = "player-play",
            controlSize = "sm",
            variant = "secondary",
            onClick = function() send_action("start") end,
        }))
    end

    table.insert(children, ui.scroll({ height = 430, gap = 6 }, rows))

    panel.render(ui.column({ gap = 10, padding = 14 }, children))
end

noctalia.state.watch("state", function(value)
    if type(value) ~= "table" then return end
    state = value

    if confirm_id then
        local still_there = false
        for _, s in ipairs(type(state.sessions) == "table" and state.sessions or {}) do
            if s.id == confirm_id then
                still_there = true
                break
            end
        end
        if not still_there then confirm_id = nil end
    end

    render()
end)

noctalia.state.watch("result", function(result)
    if type(result) ~= "table" then return end
    local seq = tonumber(result.seq) or 0
    if seq <= last_result_seq then return end
    last_result_seq = seq

    if result.action == "new" and result.ok and result.id ~= "" then
        -- The service already opened the session in a terminal.
        noctalia.notify("OpenCode", "New session created")
    elseif result.action == "delete" and result.ok then
        confirm_id = nil
        render()
        noctalia.notify("OpenCode", "Session deleted")
    elseif result.action == "start" and result.ok then
        noctalia.notify("OpenCode", "Service started")
    else
        noctalia.notifyError("OpenCode", result.error ~= "" and result.error or "Request failed")
    end
end)

function onOpen()
    render()
end

function onClose()
    confirm_id = nil
end
