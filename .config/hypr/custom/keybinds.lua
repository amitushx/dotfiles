hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

-- Cancel "toggle search on SUPER release" when SUPER is used in a combo (SUPER+Tab, SUPER+W, SUPER+click, ...)
local searchInterrupt = hl.dsp.global("quickshell:searchToggleReleaseInterrupt")
-- (catchall only works inside submaps in the Lua API, so list the keys explicitly)
local interruptKeys = { "Tab", "Return", "space", "BackSpace", "Escape", "Delete", "Left", "Right", "Up", "Down",
    "Home", "End", "Page_Up", "Page_Down", "Print", "grave", "minus", "equal", "bracketleft", "bracketright",
    "backslash", "semicolon", "apostrophe", "comma", "period", "slash" }
for c in ("abcdefghijklmnopqrstuvwxyz0123456789"):gmatch(".") do table.insert(interruptKeys, c) end
for i = 1, 12 do table.insert(interruptKeys, "F" .. i) end
for _, key in ipairs(interruptKeys) do
    hl.bind("SUPER + " .. key, searchInterrupt, { ignore_mods = true, transparent = true, non_consuming = true })
end
hl.bind("CTRL + SUPER_L", searchInterrupt)
hl.bind("CTRL + SUPER_R", searchInterrupt)
for _, button in ipairs({ "mouse:272", "mouse:273", "mouse:274", "mouse:275", "mouse:276", "mouse_up", "mouse_down" }) do
    hl.bind("SUPER + " .. button, searchInterrupt, { non_consuming = true })
end

-- SUPER + SHIFT + 1-9: move the focused window to that workspace (and follow it)
-- Keycodes 10-18 are the 1-9 row; with SHIFT held the keysyms become !@#... so match by code
for i = 1, 9 do
    hl.bind("SUPER + SHIFT + code:" .. (9 + i), function()
        hl.dispatch(hl.dsp.window.move({ workspace = workspace_in_group(i) }))
    end, { description = "Window: Move to workspace " .. i })
end
