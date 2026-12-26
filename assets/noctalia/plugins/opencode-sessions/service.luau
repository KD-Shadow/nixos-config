-- OpenCode Sessions service.
-- Talks directly to the OpenCode 2 HTTP API (basic auth, /api/* routes) and
-- publishes a small snapshot for the bar widget and panel.
--
-- It never starts or stops OpenCode itself: the CLI's own background service
-- is the source of truth, so every session you open in a terminal shows up here.

local function read_json_file(path)
    local raw = noctalia.readFile(path)
    if type(raw) ~= "string" or raw == "" then return nil end
    local ok, data = pcall(noctalia.json.decode, raw)
    if ok and type(data) == "table" then return data end
    return nil
end

-- OpenCode 2 writes its URL + password to these files. Prefer an explicit
-- plugin setting when present, otherwise autodetect from the running CLI.
local function credentials()
    local url = noctalia.getConfig("server_url")
    local password = noctalia.getConfig("password")
    local state = read_json_file("~/.local/state/opencode/service.json")
    local conf = read_json_file("~/.config/opencode/service.json")

    if type(url) ~= "string" or url == "" then
        url = (state and type(state.url) == "string" and state.url ~= "") and state.url
            or "http://127.0.0.1:49374"
    end
    if type(password) ~= "string" or password == "" then
        password = (conf and type(conf.password) == "string" and conf.password ~= "") and conf.password
            or ((state and type(state.password) == "string") and state.password or "")
    end
    return tostring(url), tostring(password)
end

local function valid_id(id)
    return type(id) == "string" and id:match("^[%w_%-]+$") ~= nil
end

local function request(method, path, body, callback)
    local url, password = credentials()
    local headers = { "Accept: application/json" }
    local body_str = ""

    if body ~= nil then
        local ok, encoded = pcall(noctalia.json.encode, body)
        if not ok then
            callback({ ok = false, status = 0, body = "could not encode request body" })
            return
        end
        body_str = encoded
        table.insert(headers, "Content-Type: application/json")
    end

    local started = noctalia.http({
        url = url .. path,
        method = method,
        body = body_str,
        headers = headers,
        basic_username = "opencode",
        basic_password = password,
        follow_redirects = false,
    }, callback)

    if not started then
        callback({ ok = false, status = 0, body = "could not start HTTP request" })
    end
end

local function http_ok(resp)
    return resp ~= nil and resp.ok == true and resp.status >= 200 and resp.status < 300
end

local function decode(resp)
    if not http_ok(resp) then return nil, "HTTP " .. tostring(resp and resp.status or 0) end
    local ok, data = pcall(noctalia.json.decode, resp.body or "")
    if not ok or type(data) ~= "table" then return nil, "invalid JSON from OpenCode" end
    return data, nil
end

local in_flight = false

local function refresh()
    if in_flight then return end
    in_flight = true

    local limit = tonumber(noctalia.getConfig("session_limit")) or 100
    if limit < 10 then limit = 10 end
    if limit > 500 then limit = 500 end

    request("GET", "/api/session?limit=" .. tostring(math.floor(limit)), nil, function(resp)
        local data, err = decode(resp)
        local sessions = {}

        if data and type(data.data) == "table" then
            for _, s in ipairs(data.data) do
                if type(s) == "table" and type(s.id) == "string" and s.id ~= "" then
                    local title = (type(s.title) == "string" and s.title ~= "") and s.title
                        or string.sub(s.id, 1, 14)
                    local directory = (type(s.location) == "table" and type(s.location.directory) == "string")
                        and s.location.directory or ""
                    local updated = (type(s.time) == "table") and tonumber(s.time.updated) or 0
                    table.insert(sessions, {
                        id = s.id,
                        title = title,
                        directory = directory,
                        updated = updated or 0,
                        active = false,
                    })
                end
            end
        end

        request("GET", "/api/session/active", nil, function(resp2)
            local active_data, active_err = decode(resp2)
            local active = {}
            if active_data and type(active_data.data) == "table" then
                for id, _ in pairs(active_data.data) do active[id] = true end
            end

            table.sort(sessions, function(a, b) return a.updated > b.updated end)
            local active_count = 0
            for _, s in ipairs(sessions) do
                if active[s.id] then
                    s.active = true
                    active_count = active_count + 1
                end
            end

            local online = (data ~= nil and active_data ~= nil)
            local url = credentials()
            noctalia.state.set("state", {
                status = online and "online" or "offline",
                error = err or active_err or "",
                sessions = sessions,
                total = #sessions,
                active_count = active_count,
                url = url,
            })
            in_flight = false
        end)
    end)
end

local function publish_result(action, seq, ok, id, err)
    noctalia.state.set("result", {
        action = action,
        seq = seq or 0,
        ok = ok == true,
        id = id or "",
        error = err or "",
    })
end

local function open_session(id)
    if not valid_id(id) then return false end
    return noctalia.runInTerminal("opencode --session " .. id) == true
end

local function new_session(seq)
    local directory = noctalia.getConfig("default_directory")
    if type(directory) ~= "string" or directory == "" then
        local st = noctalia.state.get("state")
        if type(st) == "table" and type(st.sessions) == "table" and st.sessions[1] then
            directory = st.sessions[1].directory or ""
        end
    end

    local body = {}
    if type(directory) == "string" and directory ~= "" then
        body.location = { directory = directory }
    end

    request("POST", "/api/session", body, function(resp)
        local data, err = decode(resp)
        local id = nil
        if data and type(data.data) == "table" and valid_id(data.data.id) then
            id = data.data.id
        end

        local opened = false
        if id then
            opened = open_session(id)
            if not opened then err = "could not open a terminal for the new session" end
        else
            err = err or "OpenCode did not return a session id"
        end

        publish_result("new", seq, opened, id or "", err or "")
        refresh()
    end)
end

local function delete_session(id, seq)
    if not valid_id(id) then
        publish_result("delete", seq, false, id or "", "invalid session id")
        return
    end
    request("DELETE", "/api/session/" .. id, nil, function(resp)
        if http_ok(resp) then
            publish_result("delete", seq, true, id, "")
        else
            publish_result("delete", seq, false, id, "HTTP " .. tostring(resp and resp.status or 0))
        end
        refresh()
    end)
end

local function start_service(seq)
    local accepted = noctalia.runAsync({ "opencode", "service", "start" }, function(result)
        if result and result.exitCode == 0 then
            publish_result("start", seq, true, "", "")
        else
            publish_result("start", seq, false, "", (result and result.stderr) or "could not start service")
        end
        refresh()
    end)
    if not accepted then publish_result("start", seq, false, "", "could not launch opencode") end
end

noctalia.state.watch("action", function(action)
    if type(action) ~= "table" or type(action.action) ~= "string" then return end
    local seq = tonumber(action.seq) or 0
    if action.action == "new" then
        new_session(seq)
    elseif action.action == "delete" then
        delete_session(action.id, seq)
    elseif action.action == "refresh" then
        refresh()
    elseif action.action == "start" then
        start_service(seq)
    end
end)

local function apply_interval()
    local poll = tonumber(noctalia.getConfig("poll_ms")) or 3000
    if poll < 1000 then poll = 1000 end
    if poll > 30000 then poll = 30000 end
    noctalia.setUpdateInterval(math.floor(poll))
end

function update()
    refresh()
end

function onConfigChanged()
    apply_interval()
    refresh()
end

function onIpc(event, payload)
    if event == "refresh" then
        refresh()
    elseif event == "new" then
        new_session(noctalia.nowMs())
    elseif event == "delete" and type(payload) == "string" then
        delete_session(payload, noctalia.nowMs())
    elseif event == "start" then
        start_service(noctalia.nowMs())
    end
end

apply_interval()
refresh()
