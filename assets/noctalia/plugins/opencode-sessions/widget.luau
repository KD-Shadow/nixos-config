-- Bar button for the OpenCode session manager.
-- Left click: toggle the session panel.
-- Right click: create and open a new session immediately.

local current = { status = "offline", total = 0, active_count = 0 }
local last_sent_seq = 0

local function next_seq()
    local seq = noctalia.nowMs()
    if seq <= last_sent_seq then seq = last_sent_seq + 1 end
    last_sent_seq = seq
    return seq
end

local function apply(state)
    if type(state) ~= "table" then return end
    current = state

    local text
    if state.status ~= "online" then
        text = "!"
    elseif type(state.active_count) == "number" and state.active_count > 0 then
        text = tostring(state.active_count)
    else
        text = tostring(state.total or 0)
    end

    barWidget.setGlyph("code-circle")
    barWidget.setText(text)
    barWidget.setTooltip(string.format(
        "OpenCode: %s\n%d sessions, %d active\nLeft click: sessions  •  Right click: new session",
        state.status == "online" and "connected" or "offline",
        state.total or 0,
        state.active_count or 0
    ))
end

noctalia.state.watch("state", apply)
apply(noctalia.state.get("state"))

function onClick()
    noctalia.togglePanel("sh4dow/opencode-sessions:panel")
end

function onRightClick()
    noctalia.state.set("action", { action = "new", seq = next_seq() })
end
