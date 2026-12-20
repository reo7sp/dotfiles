-- -----------------------------------------------------------------------------
-- yank file line reference
local function current_filename()
  local filename = vim.fn.expand("%")
  local cwd = vim.fn.getcwd() .. "/"
  if vim.startswith(filename, cwd) then
    return filename:sub(#cwd + 1)
  end
  return filename
end

vim.api.nvim_create_user_command("YankFilename", function()
  vim.fn.setreg("+", current_filename())
end, {})

vim.api.nvim_create_user_command("YankDirectory", function()
  vim.fn.setreg("+", vim.fn.fnamemodify(current_filename(), ":h"))
end, {})

vim.api.nvim_create_user_command("YankReference", function()
  vim.fn.setreg("+", current_filename() .. ":" .. vim.fn.line("."))
end, {})

vim.api.nvim_create_user_command("YankAbsFilename", function()
  vim.fn.setreg("+", vim.fn.expand("%:p"))
end, {})

vim.api.nvim_create_user_command("YankAbsDirectory", function()
  vim.fn.setreg("+", vim.fn.expand("%:p:h"))
end, {})

vim.api.nvim_create_user_command("YankAbsReference", function()
  vim.fn.setreg("+", vim.fn.expand("%:p") .. ":" .. vim.fn.line("."))
end, {})

vim.api.nvim_create_user_command("YankReferenceRange", function(opts)
  local line_start = math.min(opts.line1, opts.line2)
  local line_end = math.max(opts.line1, opts.line2)
  vim.fn.setreg("+", string.format("%s:%d-%d", current_filename(), line_start, line_end))
end, {
  range = true,
})

local function arc_root()
  if vim.fn.executable("arc") == 0 then
    return nil
  end

  local output = vim.system({ "arc", "root" }, { cwd = vim.fn.getcwd(), text = true }):wait()
  if output.code == 0 then
    return vim.trim(output.stdout)
  end
end

local function arc_relative_filename()
  local root = arc_root()
  if root == nil then
    vim.notify("arc root failed", vim.log.levels.ERROR)
    return nil
  end

  local filename = vim.fn.expand("%:p")
  if vim.startswith(filename, root .. "/") then
    return filename:sub(#root + 2)
  end

  vim.notify("file is not under arc root: " .. filename, vim.log.levels.ERROR)
  return nil
end

vim.api.nvim_create_user_command("YankArcFilename", function()
  local filename = arc_relative_filename()
  if filename ~= nil then
    vim.fn.setreg("+", filename)
  end
end, {})

vim.api.nvim_create_user_command("YankArcDirectory", function()
  local filename = arc_relative_filename()
  if filename ~= nil then
    vim.fn.setreg("+", vim.fn.fnamemodify(filename, ":h"))
  end
end, {})

vim.api.nvim_create_user_command("YankArcReference", function()
  local filename = arc_relative_filename()
  if filename ~= nil then
    vim.fn.setreg("+", filename .. ":" .. vim.fn.line("."))
  end
end, {})

-- -----------------------------------------------------------------------------
-- edit paths
local edit_abbreviations = {
  ea1 = "e ~/arcadia/",
  ea2 = "e ~/arcadia-2/",
  ea3 = "e ~/arcadia-3/",
  ea4 = "e ~/arcadia-4/",
}

vim.keymap.set("c", "<Space>", function()
  if vim.fn.getcmdtype() == ":" then
    local abbreviation = vim.fn.getcmdline()
    if abbreviation == "ea" then
      local directory = arc_root() or vim.fn.expand("~/arcadia")
      return "<C-U>e " .. vim.fn.fnameescape(directory .. "/")
    end

    local command = edit_abbreviations[abbreviation] or vim.fn.maparg(abbreviation, "c", true)
    if vim.startswith(command, "e ~/") and vim.endswith(command, "/") then
      return "<C-U>" .. command
    end
  end

  return "<Space>"
end, { expr = true })

-- -----------------------------------------------------------------------------
-- gui editor integration
local function run_command(args)
  local command = vim.tbl_filter(function(arg)
    return arg ~= ""
  end, args)
  local ok, process = pcall(vim.system, command, { cwd = vim.fn.getcwd(), text = true })
  if not ok then
    vim.notify(tostring(process), vim.log.levels.ERROR)
    return
  end

  local output = process:wait()
  if output.code ~= 0 then
    local message = vim.trim(output.stderr or "")
    if message == "" then
      message = string.format("%s exited with code %d", command[1], output.code)
    end
    vim.notify(message, vim.log.levels.ERROR)
  end
end

vim.api.nvim_create_user_command("Reveal", function()
  local filename = vim.api.nvim_buf_get_name(0)
  if filename == "" or vim.bo.buftype ~= "" then
    vim.notify("No file to reveal", vim.log.levels.WARN)
    return
  end
  run_command({ "open", "-R", filename })
end, { desc = "Reveal file in Finder" })

vim.api.nvim_create_user_command("RevealDirectory", function()
  run_command({ "open", vim.fn.expand("%:p:h") })
end, { desc = "Open file directory in Finder" })

vim.api.nvim_create_user_command("RevealCwd", function()
  run_command({ "open", vim.fn.getcwd() })
end, { desc = "Open working directory in Finder" })

vim.api.nvim_create_user_command("Subl", function()
  run_command({ "subl", vim.fn.expand("%:p") .. ":" .. vim.fn.line(".") })
end, { desc = "Open in Sublime Text" })

vim.api.nvim_create_user_command("SublDirectory", function()
  run_command({ "subl", vim.fn.expand("%:p:h") })
end, { desc = "Open file directory in Sublime Text" })

vim.api.nvim_create_user_command("SublCwd", function()
  run_command({ "subl", vim.fn.getcwd() })
end, { desc = "Open working directory in Sublime Text" })

vim.api.nvim_create_user_command("Smerge", function(opts)
  if opts.fargs[1] == "blame" then
    run_command({ "smerge", "blame", vim.fn.expand("%:p") })
  elseif opts.fargs[1] == "log" then
    run_command({ "smerge", "log", vim.fn.expand("%:p") })
  else
    run_command({ "smerge", vim.fn.getcwd() })
  end
end, {
  desc = "Open in Sublime Merge",
  nargs = "?",
  complete = function()
    return { "dir", "blame", "log" }
  end,
})

vim.api.nvim_create_user_command("Code", function()
  local dir = vim.fn.getcwd()
  local homedir = (vim.uv or vim.loop).os_homedir()
  if dir == homedir then
    dir = ""
  end
  run_command({ "code", dir, "-g", vim.fn.expand("%:p") .. ":" .. vim.fn.line(".") })
end, { desc = "Open in VS Code" })

vim.api.nvim_create_user_command("CodeDirectory", function()
  run_command({ "code", vim.fn.expand("%:p:h") })
end, { desc = "Open file directory in VS Code" })

vim.api.nvim_create_user_command("CodeCwd", function()
  run_command({ "code", vim.fn.getcwd() })
end, { desc = "Open working directory in VS Code" })

require("commands.custom")
