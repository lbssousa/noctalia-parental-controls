local model = require("./model.luau")
local generation = 0
local suspended = false
local ownPath, statusPath

local function publish(status)
    noctalia.state.set("status", status)
end

local function readPolicy()
    local contents = noctalia.readFile(ownPath)
    if not contents then return publish({ state = "unavailable" }) end
    if #contents > 16384 then return publish({ state = "incompatible" }) end
    local ok, policy = pcall(noctalia.json.decode, contents)
    local measurement
    if ok and type(policy) == "table" and policy.enforce == true then
        local snapshot = noctalia.readFile(statusPath)
        if snapshot and #snapshot <= 1024 then
            local valid, data = pcall(noctalia.json.decode, snapshot)
            if valid then measurement = data end
        end
    end
    local now = os.time()
    publish(model.evaluate(ok and policy, os.date("*t", now), measurement, now))
end

local function refresh()
    if suspended then return end
    if ownPath then return readPolicy() end
    generation = generation + 1
    local request = generation
    local started = noctalia.runAsync({ "id", "-u" }, function(result)
        if request ~= generation then return end
        local uid = result.exitCode == 0 and not result.timedOut and not result.stdoutTruncated
            and result.stdout:match("^(%d+)\n?$")
        if not uid or #uid > 10 then return publish({ state = "unavailable" }) end
        statusPath = "/run/noctalia-parental-controls/" .. uid .. ".json"
        ownPath = "/etc/noctalia-parental-controls/" .. uid .. ".json"
        readPolicy()
    end, 3000)
    if not started then publish({ state = "unavailable" }) end
end

function update() refresh() end

function onSuspend()
    suspended = true
    generation = generation + 1
    ownPath = nil
    publish({ state = "loading" })
end

function onResume()
    suspended = false
    ownPath = nil
    publish({ state = "loading" })
    refresh()
end

noctalia.setUpdateInterval(5000)
noctalia.state.watch("refresh", refresh)
publish({ state = "loading" })
refresh()
