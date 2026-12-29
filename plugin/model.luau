local model = {}
model.days = { "sun", "mon", "tue", "wed", "thu", "fri", "sat" }

local function validTime(value)
    return type(value) == "string" and value:match("^%d%d:[0-5]%d$") and value < "24:00"
end

local function validWindow(window)
    if type(window) ~= "table" then return false end
    for key in pairs(window) do
        if key ~= "start" and key ~= "end" then return false end
    end
    local finish = window["end"]
    return validTime(window.start) and (validTime(finish) or finish == "24:00")
        and window.start < finish
end

function model.evaluate(policy, clock, measurement, now)
    local invalid = { state = "incompatible" }
    if type(policy) ~= "table" or policy.version ~= 1 or type(policy.supervised) ~= "boolean" then
        return invalid
    end
    for key in pairs(policy) do
        if key ~= "version" and key ~= "supervised" and key ~= "schedule"
            and key ~= "enforce" and key ~= "dailyMinutes" then return invalid end
    end
    if policy.enforce ~= nil and type(policy.enforce) ~= "boolean" then return invalid end
    local limit = policy.dailyMinutes
    if limit ~= nil and (policy.enforce ~= true or type(limit) ~= "number"
        or limit < 1 or limit > 1440 or limit % 1 ~= 0) then return invalid end
    if not policy.supervised then
        if policy.schedule ~= nil or policy.enforce then return invalid end
        return { state = "unsupervised" }
    end
    if type(policy.schedule) ~= "table" then return invalid end
    local week = {}
    for day, window in pairs(policy.schedule) do
        local known = false
        for _, key in ipairs(model.days) do
            if day == key then known = true end
        end
        if not known or not validWindow(window) then return invalid end
        week[day] = window.start .. " – " .. window["end"]
    end
    local day = model.days[clock.wday]
    local status = { state = "supervised", day = day, week = week, phase = "noHours" }
    if policy.enforce then
        status.monitor = "unverified"
        status.dailyMinutes = limit
        if type(measurement) == "table" and measurement.version == 1
            and type(measurement.observedAt) == "number" and now
            and measurement.observedAt <= now and now - measurement.observedAt <= 20
            and measurement.date == os.date("%Y-%m-%d", now)
            and measurement.dailyMinutes == limit and type(measurement.requested) == "boolean" then
            status.monitor = measurement.requested and "requested" or "observed"
            local remaining = measurement.remainingSeconds
            if limit and type(remaining) == "number" and remaining >= 0
                and remaining <= limit * 60 and remaining % 1 == 0 then
                status.remainingSeconds = remaining
            end
        end
    end
    local window = policy.schedule[day]
    if window then
        local now = string.format("%02d:%02d", clock.hour, clock.min)
        if now < window.start then
            status.phase = "starts"
            status.boundary = window.start
        elseif now < window["end"] then
            status.phase = "ends"
            status.boundary = window["end"]
            local hour, minute = status.boundary:match("^(%d%d):(%d%d)$")
            status.windowSeconds = ((tonumber(hour) - clock.hour) * 60
                + tonumber(minute) - clock.min) * 60 - (clock.sec or 0)
        else
            status.phase = "closed"
        end
    end
    return status
end

function model.balance(status, tr)
    local seconds = status.remainingSeconds
    if not seconds then return tr("unknown") end
    if seconds == 0 then return tr("exhausted") end
    if seconds < 60 then return "< 1 min" end
    return tostring(math.floor(seconds / 60)) .. " min"
end

function model.summary(status, tr)
    if status.state ~= "supervised" then return tr(status.state) end
    if status.remainingSeconds and status.windowSeconds and status.remainingSeconds < status.windowSeconds then
        return tr("balance") .. " · " .. model.balance(status, tr)
    end
    local suffix = status.boundary and (" " .. status.boundary) or ""
    return tr(status.phase) .. suffix
end

return model
