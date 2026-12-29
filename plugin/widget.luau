local model = require("./model.luau")

local function render(status)
    local text = model.summary(status or { state = "loading" }, noctalia.tr)
    barWidget.setGlyph("shield")
    barWidget.setText(noctalia.getConfig("discreet") and "" or text)
    barWidget.setTooltip(noctalia.tr("title") .. " · " .. text)
end

function onClick()
    noctalia.togglePanel("lbssousa/parental-controls:panel")
end

function update()
    render(noctalia.state.get("status"))
end

noctalia.state.watch("status", render)
update()
