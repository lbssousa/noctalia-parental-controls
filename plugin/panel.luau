local model = require("./model.luau")
local tr = noctalia.tr
local opened = false

local function render(status)
    if not opened then return end
    status = status or { state = "loading" }
    local rows = {}
    local function line(text, heading)
        table.insert(rows, ui.label({
            text = text, maxWidth = 300, maxLines = 4,
            fontSize = heading and 18 or 14, fontWeight = heading and "bold" or "normal",
        }))
    end
    line(tr("title"), true)
    line(model.summary(status, tr))
    if status.state == "supervised" then
        for i = 2, 8 do
            local day = model.days[(i - 1) % 7 + 1]
            local label = tr(day)
            if day == status.day then label = label .. " (" .. tr("today") .. ")" end
            line(label .. " · " .. (status.week[day] or tr("none")))
        end
        if status.dailyMinutes then
            line(tr("balance") .. " · " .. model.balance(status, tr))
        end
        if status.monitor then
            line(tr(status.monitor))
            line(tr(status.dailyMinutes and "quotaHelp" or "lockHelp"))
        else
            line(tr("help"))
        end
    end
    line(tr("localData"), true)
    line(tr("pluginHistory"))
    line(tr(status.remainingSeconds ~= nil and "usageMeasured" or "usageUnknown"))
    table.insert(rows, ui.button({ text = tr("refresh"), onClick = "refresh", glyph = "refresh" }))
    panel.render(ui.scroll({ flexGrow = 1, gap = 10, padding = 12 }, rows))
end

function refresh()
    noctalia.state.set("refresh", noctalia.nowMs())
end

function onOpen()
    opened = true
    render(noctalia.state.get("status"))
    refresh()
end

function onClose() opened = false end
noctalia.state.watch("status", render)
