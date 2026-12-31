--!nonstrict
local running = false

local function render()
  shortcut.setLabel(noctalia.tr("label"))
  shortcut.setIcon("topology-star-3")
  shortcut.setActive(running)
end

function update()
  noctalia.runAsync("tailscale status --json --peers=false | jq -r .BackendState", function(result)
    running = string.find(result.stdout or "", "Running", 1, true) ~= nil
    render()
  end, 5000)
end

-- Tailnet does the switching, so its bar icon and messages stay right.
function onClick()
  noctalia.runAsync(`noctalia msg plugin rylos/tailnet:poller all {if running then "down" else "up"}`)
end

-- Through a command rather than togglePanel, so the panel opens centred and not at the mouse.
function onRightClick()
  noctalia.runAsync("noctalia msg panel-toggle rylos/tailnet:panel")
end

render()
noctalia.setUpdateInterval(2000)
