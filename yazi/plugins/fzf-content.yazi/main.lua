--- @since 26.5.6
-- Fuzzy search file contents (rg | fzf) and reveal the chosen file in yazi.

local cwd = ya.sync(function() return cx.active.current.cwd end)

local SCRIPT = [[
for t in rg fzf; do command -v "$t" >/dev/null 2>&1 || { echo "missing:$t"; exit 3; }; done
if command -v bat >/dev/null 2>&1; then
  PREVIEW='bat --color=always --style=numbers --highlight-line {2} -- {1}'
else
  PREVIEW='sed -n "1,200p" {1}'
fi
rg --line-number --no-heading --color=always --smart-case --hidden --glob '!.git' '' 2>/dev/null |
  fzf --ansi --delimiter : --nth 3.. \
      --prompt 'inhoud> ' \
      --preview "$PREVIEW" \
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
	local missing = output.stdout:match("^missing:(%S+)")
	if missing then
		return fail(missing .. " is not installed (needed for content search)")
	end
	if output.status.code == 127 then
		return fail("a command was not found (needs rg and fzf)")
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
