--- @since 26.5.6
-- Fuzzy search file contents (rg | fzf) and reveal the chosen file in yazi.

local cwd = ya.sync(function() return cx.active.current.cwd end)

local SCRIPT = [[
rg --line-number --no-heading --color=always --smart-case --hidden --glob '!.git' '' 2>/dev/null |
  fzf --ansi --delimiter : --nth 3.. \
      --prompt 'inhoud> ' \
      --preview 'bat --color=always --style=numbers --highlight-line {2} -- {1}' \
      --preview-window 'right,60%,+{2}-/2'
]]

local function fail(msg)
	ya.notify { title = "fzf-content", content = msg, timeout = 5, level = "error" }
end

local function entry()
	ya.emit("escape", { visual = true })
	local _permit = ui.hide()
	local dir = cwd()

	local child, err = Command("sh")
		:arg({ "-c", SCRIPT })
		:cwd(tostring(dir))
		:stdin(Command.INHERIT)
		:stdout(Command.PIPED)
		:stderr(Command.INHERIT)
		:spawn()
	if not child then
		return fail("Kon fzf niet starten: " .. tostring(err))
	end

	local output, err = child:wait_with_output()
	if not output then
		return fail("Fout: " .. tostring(err))
	end
	-- 130 = Esc/Ctrl-C, 1 = no match: just do nothing
	if not output.status.success then
		return
	end

	local path = output.stdout:match("^([^:]+):%d+:")
	if path then
		ya.emit("reveal", { dir:join(path) })
	end
end

return { entry = entry }
