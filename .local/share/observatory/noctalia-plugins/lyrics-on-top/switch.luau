--!nonstrict
-- Places the lyrics where the settings say. Super+Y runs:
--   noctalia msg plugin pan/lyrics-on-top:switch all toggle || noctalia msg plugins enable pan/lyrics-on-top
-- Hiding switches the whole plugin off, so nothing of it runs or stays in memory; the second half switches it on again.
local HIDDEN = noctalia.pluginDataDir() .. "/hidden" -- there while Super+Y has it hidden

local function place()
  local position = noctalia.getConfig("position") or "bottom"
  local y = noctalia.getConfig("edge_y") or 40
  local x = noctalia.getConfig("edge_x") or 40
  local anchors = {}
  for _, side in ipairs({ "top", "bottom", "left", "right" }) do
    if string.find(position, side, 1, true) then
      table.insert(anchors, side)
    end
  end
  noctalia.layer.configure("overlay", {
    anchors = anchors,
    margins = { top = y, bottom = y, left = x, right = x },
    output = noctalia.getConfig("screen") or "all",
  })
end

place()
noctalia.layer.show("overlay")
if noctalia.fileExists(HIDDEN) then
  noctalia.removeFile(HIDDEN)
  noctalia.osd.show("microphone-2", "Lyrics on")
end

-- Noctalia rebuilds the layer, hidden and at its default place, whenever a setting changes.
function onConfigChanged()
  place()
  noctalia.layer.show("overlay")
end

function onIpc(event)
  if event == "toggle" then
    noctalia.writeFile(HIDDEN, "")
    noctalia.osd.show("microphone-2", "Lyrics off", { inactive = true })
    noctalia.runAsync("noctalia msg plugins disable pan/lyrics-on-top")
  end
end
