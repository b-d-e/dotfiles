-- Live markdown preview in a floating webview window (toppair/peek.nvim).
-- Needs `deno` on PATH (Brewfile) — lazy builds the bundled preview app with it.
--
-- On macOS the preview is a borrowed deno-webview window: it opens centred and
-- steals focus. `scripts/peek-tile.js` puts the terminal and the preview side by
-- side on the current screen and hands focus back. See that file for why this is
-- tiled halves rather than a native fullscreen Split View.

local filetypes = { "markdown" }

local tile = {
  enabled = vim.fn.has "macunix" == 1 and vim.fn.executable "osascript" == 1,
  ratio = 0.5, -- share of the screen width the terminal keeps, on the left
  restore_on_close = true, -- put the terminal window back where it was
}

local function run_tile(cmd)
  if not tile.enabled then return end
  local script = vim.fn.stdpath "config" .. "/scripts/peek-tile.js"
  vim.system(
    { "osascript", "-l", "JavaScript", script, cmd, tostring(tile.ratio) },
    { text = true },
    function(res)
      local out = vim.trim((res.stdout or "") .. (res.stderr or ""))
      if res.code ~= 0 or not (out == "tiled" or out == "restored") then
        vim.schedule(
          function() vim.notify("peek tiling: " .. (out ~= "" and out or "failed"), vim.log.levels.WARN) end
        )
      end
    end
  )
end

local function open()
  -- Only tile once we know peek will actually open a window — otherwise it
  -- warns about the filetype and we've pulled the terminal around for nothing.
  if vim.tbl_contains(filetypes, vim.bo.filetype) then
    -- The tiler records which window is frontmost (the terminal, since we
    -- haven't opened the preview yet), then waits for the preview to appear.
    run_tile "tile"
  end
  require("peek").open()
end

local function close()
  require("peek").close()
  if tile.restore_on_close then run_tile "restore" end
end

---@type LazySpec
return {
  "toppair/peek.nvim",
  build = "deno task --quiet build:fast",
  ft = filetypes,
  opts = {
    auto_load = true, -- open the preview when entering a markdown buffer that already has one
    close_on_bdelete = true,
    syntax = true,
    theme = "dark",
    update_on_change = true,
    app = "webview", -- "webview" | "browser" | { "<path to browser>", "<args>" }
    filetype = filetypes,
    throttle_at = 200000, -- start throttling at ~200kB of markdown
    throttle_time = "auto",
  },
  config = function(_, opts)
    require("peek").setup(opts)
    vim.api.nvim_create_user_command("PeekOpen", open, { desc = "Open markdown preview" })
    vim.api.nvim_create_user_command("PeekClose", close, { desc = "Close markdown preview" })
  end,
  keys = {
    {
      "<Leader>mp",
      function()
        if require("peek").is_open() then
          close()
        else
          open()
        end
      end,
      ft = filetypes,
      desc = "Toggle markdown preview",
    },
  },
}
