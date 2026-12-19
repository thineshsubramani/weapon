local e = vim.env
local termux = e.TERMUX_VERSION ~= nil or e.TERMUX_APP__APP_VERSION_NAME ~= nil
  or (e.PREFIX or ""):match("/com%.termux/files/usr$") ~= nil
return {
  termux = termux,
  local_tablet = termux and not (e.SSH_TTY or e.SSH_CONNECTION or e.TMUX or e.STY),
  windows = vim.fn.has "win32" == 1,
  container = e.WEAPON_OFFLINE == "1",
}
