local model = require("./model.luau")
local tr = noctalia.tr
local opened, notices, refreshFocused = false, false, false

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
    if status.state == "supervised" and not notices then
        for i = 2, 8 do
            local day = model.days[(i - 1) % 7 + 1]
            local label = tr(day)
            if day == status.day then label = label .. " (" .. tr("today") .. ")" end
            line(label .. " · " .. (status.week[day] or tr("none")))
        end
        if status.dailyMinutes then
            line(tr("balance") .. " · " .. model.balance(status, tr))
        end
        line(tr(status.monitor or "informational"))
    elseif status.state == "supervised" then
        if status.monitor then
            line(tr(status.monitor))
            line(tr(status.dailyMinutes and "quotaHelp" or "lockHelp"))
        else
            line(tr("help"))
        end
    end
    if notices then
        line(tr("localData"), true)
        line(tr("pluginHistory"))
        line(tr(status.remainingSeconds ~= nil and "usageMeasured" or "usageUnknown"))
    end
    local function button(label, action, focused)
        return ui.button({
            text = (focused and "Enter · " or "") .. tr(label), onClick = action,
        })
    end
    panel.render(ui.column({ flexGrow = 1, gap = 8 }, {
        ui.scroll({ flexGrow = 1, gap = 5, padding = 5 }, rows),
        ui.row({ gap = 8, justify = "center" }, {
            button(notices and "schedule" or "notices", "toggleNotices", not refreshFocused),
            button("refresh", "refresh", refreshFocused),
        }),
    }))
end

local function redraw()
    render(noctalia.state.get("status"))
end

function toggleNotices()
    notices, refreshFocused = not notices, false
    redraw()
end

function refresh()
    notices, refreshFocused = false, true
    noctalia.state.set("refresh", noctalia.nowMs())
    redraw()
end

function onKey(chord, pressed, repeated)
    if not opened or not pressed or repeated then return end
    if chord == "tab" or chord == "shift+tab" then
        refreshFocused = not refreshFocused
        redraw()
    elseif chord == "return" or chord == "space" then
        if refreshFocused then refresh() else toggleNotices() end
    end
end

function onOpen()
    opened, notices, refreshFocused = true, false, false
    redraw()
    noctalia.state.set("refresh", noctalia.nowMs())
end

function onClose() opened = false end
noctalia.state.watch("status", render)
