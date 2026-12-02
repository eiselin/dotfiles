# Machine facts

Goes in ~/.pi/agent/AGENTS.md, not in a project. pi concatenates this with every
AGENTS.md it finds up the directory tree, so state these once here.

## This machine: macOS on Apple Silicon, BSD userland

Probe before relying on GNU tools:
`command -v gsed gdate gtimeout rg >/dev/null 2>&1; echo $?`

| GNU form | Use here |
|---|---|
| `sed -i 's/a/b/' f` | `sed -i '' 's/a/b/' f` |
| `stat -c '%s'` | `stat -f '%z'` |
| `find . -printf` | `find . -exec`. `rg --files` is not equivalent: it honours .gitignore and skips dotfiles. |
| `grep -P '\d+'` | `rg '\d+'`. `grep -E` is NOT equivalent: ERE has no `\d`, `\b`, lazy quantifiers or lookaround, and `grep -E '\d'` silently matches the letter `d`. |
| `date -d "2026-01-01"` | parse: `date -j -f "%Y-%m-%d" "2026-01-01" +%s` · arithmetic: `date -v+5d` |
| `timeout 30 cmd` | `gtimeout 30 cmd`, else `perl -e 'alarm shift; exec @ARGV' 30 cmd`. Never drop the timeout. |
| `xargs -r` | drop `-r`. BSD xargs already skips execution on empty input; older Apple builds reject the flag. |

`readlink -f` works on macOS 12.3+ and `realpath` on 13+. Use them.

Case-only renames: APFS is case-insensitive but case-preserving and git sets
`core.ignorecase=true`, so plain `mv Foo foo` is invisible to git. `git mv Foo foo`
works for files. For directories it fails loudly with
`fatal: renaming 'Foo' failed: Invalid argument`: go via a temp name
(`git mv Foo tmp && git mv tmp foo`), which stages into one commit.
