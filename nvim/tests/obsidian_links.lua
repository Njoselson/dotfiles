-- Headless test: nvim --headless -u NONE --cmd "set rtp+=<repo>/nvim" -c "luafile <this>" -c "qa!"
local M = require("config.obsidian_links")
local vault = vim.fn.expand("~/obsidian")

local function check(name, cond)
  print((cond and "PASS " or "FAIL ") .. name)
end

local p = M.resolve("Terminal Coding Workflow", vault)
check("plain link", #p == 1 and p[1]:find("4. Knowledge/Terminal Coding Workflow.md", 1, true) ~= nil)

local p2, h2 = M.resolve("Terminal Coding Workflow#Setup", vault)
check("heading", #p2 == 1 and h2 == "Setup")

local p3, h3 = M.resolve("Terminal Coding Workflow#Setup|alias", vault)
check("heading and alias", #p3 == 1 and h3 == "Setup")

local p4 = M.resolve("Terminal Coding Workflow|alias", vault)
check("alias", #p4 == 1)

local p5 = M.resolve("AGENTS", vault)
check("duplicate basename", #p5 > 1)

local p6 = M.resolve("No Such Note Zzz Qqq", vault)
check("missing note", #p6 == 0)

local p7 = M.resolve("4. Knowledge/Terminal Coding Workflow", vault)
check("folder path", #p7 == 1)
