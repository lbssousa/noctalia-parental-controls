-- Synthetic tests. Run from the repository root with Lua 5.2+.
local model = dofile("plugin/model.luau")
local function tr(key) return key end
local function window(first, last)
    return {start = first, ["end"] = last}
end
local raw = {version = 1, supervised = true, schedule = {
    mon = window("08:00", "20:00"), sat = window("00:00", "24:00"),
}}
local function evaluate(day, hour, min)
    return model.evaluate(raw, {wday = day, hour = hour, min = min})
end
assert(model.evaluate({version = 1, supervised = false}).state == "unsupervised")
assert(model.evaluate({version = 1, supervised = true}).state == "incompatible")
assert(model.evaluate({version = 2, supervised = false}).state == "incompatible")
assert(model.evaluate({}).state == "incompatible")
assert(model.summary(evaluate(2, 7, 59), tr) == "starts 08:00")
assert(model.summary(evaluate(2, 8, 0), tr) == "ends 20:00")
assert(evaluate(2, 19, 59).phase == "ends")
assert(evaluate(2, 20, 0).phase == "closed")
assert(evaluate(7, 23, 59).phase == "ends")
assert(evaluate(1, 0, 0).phase == "noHours")
for _, invalid in ipairs({window("8:30", "09:00"), window("12:60", "13:00"),
    window("19:00", "08:00"), window("12:00", "12:00"), window("08:00", "24:01")}) do
    raw.schedule.wed = invalid
    assert(evaluate(2, 8, 0).state == "incompatible")
end
raw.schedule.wed = nil

-- Simulate Noctalia callbacks, including replies out of order.
local pending, watchers, shared = {}, {}, {}
local contents = "valid"
package.loaded["./model.luau"] = model
noctalia = {
    tr = tr,
    nowMs = function() return 1000000 end,
    setUpdateInterval = function(t) assert(t == 5000) end,
    state = {
        watch = function(key, cb) watchers[key] = cb end,
        get = function(key) return shared[key] end,
        set = function(key, value)
            shared[key] = value
            if watchers[key] then watchers[key](value) end
        end,
    },
    readFile = function(path)
        assert(path == "/etc/noctalia-parental-controls/1000.json")
        return contents
    end,
    json = { decode = function(text)
        if text == "valid" then return raw end
        error("bad json")
    end },
    runAsync = function(argv, cb, timeout)
        assert(argv[1] == "id" and argv[2] == "-u" and timeout == 3000)
        table.insert(pending, cb)
        return true
    end,
}
local function reply(text)
    table.remove(pending, 1)({exitCode = 0, stdout = text})
end
dofile("plugin/service.luau")
assert(shared.status.state == "loading")
reply("bad")
assert(shared.status.state == "unavailable")
update()
table.remove(pending, 1)({timedOut = true})
assert(shared.status.state == "unavailable")
update()
onSuspend()
onResume()
reply("1001")
assert(shared.status.state == "loading")
reply("1000\n")
assert(shared.status.state == "supervised")
contents = nil
update()
assert(shared.status.state == "unavailable" and not shared.status.week)
contents = "invalid"
update()
assert(shared.status.state == "incompatible")

-- A1: each session starts a fresh service and panel on Monday at noon.
local files = {
    ["/etc/noctalia-parental-controls/1000.json"] = "first",
    ["/etc/noctalia-parental-controls/1001.json"] = "second",
}
local policies = {
    first = raw,
    second = { version = 1, supervised = true, schedule = { mon = window("13:00", "16:00") } },
}
noctalia.json.decode = function(text) return policies[text] end
local originalDate = os.date
os.date = function() return { wday = 2, hour = 12, min = 0 } end
local rows
panel = { render = function(children) rows = children end }
ui = {
    label = function(props) return props end,
    button = function(props) return props end,
    scroll = function(_, children) return children end,
}

local function checkSession(uid, monday, summary, saturday)
    pending, watchers, shared, rows = {}, {}, {}, nil
    noctalia.readFile = function(path)
        assert(path == "/etc/noctalia-parental-controls/" .. uid .. ".json")
        return files[path]
    end
    dofile("plugin/service.luau")
    reply(uid .. "\n")
    dofile("plugin/panel.luau")
    onOpen()
    assert(rows[2].text == summary)
    assert(rows[3].text == "mon (today) · " .. monday)
    assert(rows[8].text == "sat · " .. saturday)
    onClose()

    local discreet, text, glyph, tooltip = false
    noctalia.getConfig = function(key)
        assert(key == "discreet")
        return discreet
    end
    barWidget = {
        setText = function(value) text = value end,
        setGlyph = function(value) glyph = value end,
        setTooltip = function(value) tooltip = value end,
    }
    dofile("plugin/widget.luau")
    assert(text == summary)
    discreet = true
    update()
    assert(text == "" and glyph == "shield" and tooltip == "title · " .. summary)
end

checkSession("1000", "08:00 – 20:00", "ends 20:00", "00:00 – 24:00")
checkSession("1001", "13:00 – 16:00", "starts 13:00", "none")
os.date = originalDate
print("Model, service, panel and widget simulations passed")

-- A3: current local measurements only. A shorter window takes precedence.
local now = os.time()
local clock = { wday = 2, hour = 19, min = 45, sec = 0 }
raw.enforce, raw.dailyMinutes = true, 60
local snapshot = {version=1, dailyMinutes=60, observedAt=now, date=os.date("%Y-%m-%d", now), requested=false}
local function remaining(value)
    snapshot.remainingSeconds = value
    return model.evaluate(raw, clock, snapshot, now)
end
assert(model.balance(remaining(nil), tr) == "unknown")
assert(model.summary(remaining(2520), tr) == "ends 20:00")
assert(model.summary(remaining(600), tr) == "balance · 10 min")
assert(model.balance(remaining(59), tr) == "< 1 min")
assert(model.balance(remaining(0), tr) == "exhausted")
assert(not remaining(3601).remainingSeconds)
snapshot.observedAt = now - 21
assert(not remaining(600).remainingSeconds)
snapshot.observedAt, snapshot.date = now, "2000-01-01"
assert(not remaining(600).remainingSeconds)
raw.enforce = false
assert(remaining(600).state == "incompatible")

-- A7: the panel distinguishes plugin history from measured daily usage.
pending, watchers, shared, rows = {}, {}, {}, nil
dofile("plugin/panel.luau")
onOpen()
local function checkCollection(expected)
    assert(rows[#rows - 3].text == "localData")
    assert(rows[#rows - 2].text == "pluginHistory")
    assert(rows[#rows - 1].text == expected)
    assert(rows[#rows].onClick == "refresh")
    for i = 1, #rows - 4 do
        assert(rows[i].text ~= "usageMeasured" and rows[i].text ~= "usageUnknown")
    end
end
checkCollection("usageUnknown")
assert(rows[2].text == "loading")

local function show(status, expected)
    noctalia.state.set("status", status)
    assert(rows[2].text == model.summary(status, tr))
    checkCollection(expected)
end
raw.enforce = true
snapshot.date = os.date("%Y-%m-%d", now)
show(remaining(600), "usageMeasured")
show({state = "loading"}, "usageUnknown")
snapshot.requested = true
show(remaining(0), "usageMeasured")
show(remaining(nil), "usageUnknown")
show(remaining(3601), "usageUnknown")
snapshot.observedAt = now - 21
show(remaining(600), "usageUnknown")
snapshot.observedAt = now
show(remaining(600), "usageMeasured")
show({state = "unavailable"}, "usageUnknown")
show(model.evaluate(raw, clock), "usageUnknown")
show(model.evaluate({}), "usageUnknown")
show(model.evaluate({version = 1, supervised = false}), "usageUnknown")
raw.dailyMinutes, snapshot.dailyMinutes = nil, nil
show(remaining(nil), "usageUnknown")
raw.enforce = false
show(model.evaluate(raw, clock), "usageUnknown")
onClose()
print("A7 local data collection panel simulations passed")
