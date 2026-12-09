-- Basic options
vim.opt.number = true            -- Line numbers
vim.opt.relativenumber = true    -- Relative line numbers
vim.opt.cursorline = true        -- Highlight current line
-- smartindent removed: filetype indent (e.g. Ruby's) handles indentation per language
vim.opt.wrap = false             -- Don't wrap lines
vim.opt.signcolumn = "yes"       -- Always show the sign gutter, so text doesn't shift when warnings appear
vim.opt.undofile = true          -- Persistent undo
vim.opt.clipboard = "unnamedplus" -- System clipboard integration
vim.opt.termguicolors = true     -- True color support
vim.opt.ignorecase = true        -- Case insensitive search
vim.opt.smartcase = true         -- Case sensitive when uppercase present 
vim.opt.mouse = "a"              -- Enable mouse support 
vim.opt.tabstop = 2              -- 2 spaces for tabs 
vim.opt.shiftwidth = 2           -- 2 spaces for indentation 
vim.opt.expandtab = true         -- Use spaces instead of tabs 
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable", -- latest stable release
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)
-- Plugins
require("lazy").setup({

  -- Colorschemes: managed by the `theme` script (~/.local/bin/theme), which writes
  -- lua/theme_switcher/. Its plugin specs are lazy; the chosen dark/light scheme
  -- follows macOS appearance and changes live when `theme` is run.
  (function() local ok, ts = pcall(require, "theme_switcher"); return ok and ts.plugins or {} end)(),

  -- Switch 'background' when macOS toggles dark/light mode
  {
    "f-person/auto-dark-mode.nvim",
    lazy = false,
    opts = {
      update_interval = 3000,
      set_dark_mode = function()
        pcall(function() require("theme_switcher").apply("dark") end)
      end,
      set_light_mode = function()
        pcall(function() require("theme_switcher").apply("light") end)
      end,
    },
  },

  -- Treesitter for syntax highlighting (main branch, requires Neovim 0.12+)
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false, -- the main branch does not support lazy-loading
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").setup({})

      -- Most common software development file types
      require("nvim-treesitter").install({
        "bash", "c", "cpp", "css", "diff", "dockerfile", "gitcommit", "gitignore",
        "go", "graphql", "html", "ini", "java", "javascript", "json",
        "kotlin", "lua", "make", "markdown", "markdown_inline", "python", "regex",
        "ruby", "rust", "scss", "sql", "swift", "toml", "tsx", "typescript",
        "vim", "vimdoc", "xml", "yaml",
      })

      -- On this branch highlighting is not enabled automatically: start the
      -- treesitter highlighter for every buffer whose parser is available.
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "*",
        callback = function(args)
          pcall(vim.treesitter.start, args.buf)
        end,
      })

      -- Ruby indentation via treesitter. Vim's built-in Ruby indenter relies on
      -- regex syntax highlighting, which treesitter.start switches off, so it
      -- silently stops indenting. Scheduled so it runs after the indent script.
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "ruby",
        callback = function(args)
          vim.schedule(function()
            if vim.api.nvim_buf_is_valid(args.buf) then
              vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
            end
          end)
        end,
      })
    end,
  },
  
  -- Telescope (fuzzy finder)
  {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<leader>ff", "<cmd>Telescope find_files<cr>", desc = "Find Files" },
      { "<leader>fg", "<cmd>Telescope live_grep<cr>", desc = "Live Grep" },
      { "<leader>fb", "<cmd>Telescope buffers<cr>", desc = "Buffers" },
      { "<leader>fh", "<cmd>Telescope help_tags<cr>", desc = "Help Tags" },
      { "<leader>fr", "<cmd>Telescope git_files show_untracked=true<cr>", desc = "Find in Repo (git root, incl. untracked)" },
      {
        "<leader>fG",
        function()
          -- live_grep from the git root of the current buffer (falls back to cwd outside a repo)
          require("telescope.builtin").live_grep({ cwd = vim.fs.root(0, ".git") or vim.uv.cwd() })
        end,
        desc = "Grep in Repo (git root)",
      },
    },
    config = function()
      local telescope = require("telescope")
      local actions = require("telescope.actions")

      telescope.setup({
        defaults = {
          mappings = {
            i = {
              ["<esc>"] = actions.close,
              ["<C-j>"] = actions.move_selection_next,
              ["<C-k>"] = actions.move_selection_previous,
            },
          },
          layout_strategy = "horizontal",
          layout_config = {
            width = 0.9,
            height = 0.8,
            prompt_position = "top",
          },
          sorting_strategy = "ascending",
        },
      })
    end,
  },

  -- File explorer
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },
    keys = {
      { "<leader>e", "<cmd>Neotree toggle<cr>", desc = "Toggle file explorer" },
      { "<leader>o", "<cmd>Neotree focus<cr>", desc = "Focus file explorer" },
    },
    config = function()
      vim.api.nvim_set_hl(0, "NeoTreeNormal", { bg = "none" })
      vim.api.nvim_set_hl(0, "NeoTreeNormalNC", { bg = "none" })
      vim.api.nvim_set_hl(0, "NeoTreeEndOfBuffer", { bg = "none" })
      require("neo-tree").setup({
        close_if_last_window = true,
        window = {
          width = 30,
          mappings = {
            ["<space>"] = "none", -- don't conflict with leader
            ["l"] = "open",
            ["h"] = "close_node",
            ["v"] = "open_vsplit",
            ["s"] = "open_split",
          },
        },
        filesystem = {
          follow_current_file = { enabled = true },
          hide_dotfiles = false,
          filtered_items = {
            hide_gitignored = false,
          },
        },
      })
    end,
  },

  -- Lazygit
  {
    "kdheepak/lazygit.nvim",
    cmd = {
      "LazyGit",
      "LazyGitConfig",
      "LazyGitCurrentFile",
      "LazyGitFilter",
      "LazyGitFilterCurrentFile",
    },
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<leader>gg", "<cmd>LazyGit<cr>", desc = "LazyGit" },
      { "<leader>gf", "<cmd>LazyGitFilterCurrentFile<cr>", desc = "LazyGit current file history" },
      { "<leader>gl", "<cmd>LazyGitFilter<cr>", desc = "LazyGit filter" },
    },
  },

  -- Flash: jump anywhere on screen with a few keystrokes.
  -- s: type 1-2 chars, then the label · S: select a treesitter node · in an operator (d/y/c):
  -- r remote jump, R treesitter search · while searching with / : <C-s> toggles flash labels.
  -- f/F/t/T and ; , also get labels and work across lines.
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = {},
    keys = {
      { "s", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash" },
      { "S", mode = { "n", "x", "o" }, function() require("flash").treesitter() end, desc = "Flash Treesitter" },
      { "r", mode = "o", function() require("flash").remote() end, desc = "Remote Flash" },
      { "R", mode = { "o", "x" }, function() require("flash").treesitter_search() end, desc = "Treesitter Search" },
      { "<c-s>", mode = { "c" }, function() require("flash").toggle() end, desc = "Toggle Flash Search" },
    },
  },

  -- Auto-insert `end` after def/class/do/if in Ruby (and Lua, Vimscript)
  { "tpope/vim-endwise" },

  -- Language servers (Neovim 0.11+ API; lspconfig only supplies server defaults)
  -- ruby_lsp: inline rubocop diagnostics, go-to-definition, hover. Needs `gem install ruby-lsp`.
  -- Keys: K hover, gd definition, <leader>e show diagnostic, [d / ]d prev/next diagnostic
  {
    "neovim/nvim-lspconfig",
    lazy = false,
    dependencies = { "hrsh7th/cmp-nvim-lsp" },
    config = function()
      vim.lsp.config("*", {
        capabilities = require("cmp_nvim_lsp").default_capabilities(),
      })
      vim.lsp.enable("ruby_lsp")
      -- ts_ls: TypeScript/JavaScript/TSX type errors, hover, go-to-definition.
      -- Uses the project's own TypeScript (web/node_modules) when present.
      vim.lsp.enable("ts_ls")
      vim.keymap.set("n", "gd", vim.lsp.buf.definition, { desc = "Go to definition" })
      vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, { desc = "Show diagnostic" })
      -- Calm diagnostics: text only on the cursor line, underline + gutter sign elsewhere,
      -- nothing updates while typing, errors win over warnings on the same line.
      vim.diagnostic.config({
        virtual_text = { current_line = true },
        underline = true,
        signs = true,
        update_in_insert = false,
        severity_sort = true,
        float = { border = "rounded", source = true },
      })
    end,
  },

  -- Format on save. Ruby: the project's rubocop (via bundle exec), safe autocorrect only.
  -- :ConformInfo shows what runs for the current buffer.
  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    cmd = "ConformInfo",
    opts = {
      formatters_by_ft = {
        ruby = { "rubocop" },
      },
      formatters = {
        rubocop = {
          command = "bundle",
          prepend_args = { "exec", "rubocop" },
          -- Run from the nearest folder with a Gemfile (e.g. api/), not nvim's cwd;
          -- skip silently for Ruby files outside a Bundler project.
          cwd = function(_, ctx)
            return vim.fs.root(ctx.dirname, "Gemfile")
          end,
          require_cwd = true,
        },
      },
      format_on_save = { timeout_ms = 3000, lsp_format = "fallback" },
    },
  },

  -- Completion
  {
    "hrsh7th/nvim-cmp",
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
      "hrsh7th/cmp-buffer",
      "hrsh7th/cmp-path",
      "hrsh7th/cmp-cmdline",
      "L3MON4D3/LuaSnip",
      "saadparwaiz1/cmp_luasnip",
    },
    config = function()
      local cmp = require("cmp")
      local luasnip = require("luasnip")

      cmp.setup({
        snippet = {
          expand = function(args)
            luasnip.lsp_expand(args.body)
          end,
        },
        mapping = cmp.mapping.preset.insert({
          ["<C-b>"] = cmp.mapping.scroll_docs(-4),
          ["<C-f>"] = cmp.mapping.scroll_docs(4),
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<C-e>"] = cmp.mapping.abort(),
          ["<CR>"] = cmp.mapping.confirm({ select = true }),
          ["<Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_next_item()
            elseif luasnip.expand_or_jumpable() then
              luasnip.expand_or_jump()
            else
              fallback()
            end
          end, { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_prev_item()
            elseif luasnip.jumpable(-1) then
              luasnip.jump(-1)
            else
              fallback()
            end
          end, { "i", "s" }),
        }),
        sources = cmp.config.sources({
          { name = "nvim_lsp" },
          { name = "luasnip" },
          { name = "buffer" },
          { name = "path" },
        }),
      })

      -- Command line completion
      cmp.setup.cmdline(":", {
        mapping = cmp.mapping.preset.cmdline(),
        sources = {
          { name = "path" },
          { name = "cmdline" },
        },
      })
    end,
  },

})


-- ayu-dark readability: neovim-ayu colours line numbers with its indent-guide colour
-- (#1E222A on #0B0E14, near invisible) and its cursor line (#11151C) barely differs
-- from the background. Use ayu's comment colour for numbers and its indent-guide colour (#1E222A) for a visible cursor line.
vim.api.nvim_create_autocmd("ColorScheme", {
  pattern = "ayu-dark",
  callback = function()
    vim.api.nvim_set_hl(0, "LineNr", { fg = "#636A72" })
    vim.api.nvim_set_hl(0, "CursorLine", { bg = "#1E222A" })
    vim.api.nvim_set_hl(0, "CursorLineNr", { fg = "#E6B450", bg = "#1E222A", bold = true })
  end,
})

-- flexoki readability for HTML/JSX: the theme colours tags, attributes, tag brackets
-- and strings all in cyan (and built-in JSX tags like <div> in grey), so markup looks
-- unhighlighted. Give each part its own flexoki colour (-400 shades dark, -600 light).
vim.api.nvim_create_autocmd("ColorScheme", {
  pattern = "flexoki*",
  callback = function()
    local dark = vim.o.background == "dark"
    local blue = dark and "#4385BE" or "#205EA6"
    local yellow = dark and "#D0A215" or "#AD8301"
    local muted = dark and "#878580" or "#6F6E69"
    vim.api.nvim_set_hl(0, "@tag", { fg = blue })
    vim.api.nvim_set_hl(0, "@tag.builtin", { fg = blue })
    vim.api.nvim_set_hl(0, "@tag.attribute", { fg = yellow })
    vim.api.nvim_set_hl(0, "@tag.delimiter", { fg = muted })
  end,
})

-- Keep neo-tree's background transparent under every colorscheme
vim.api.nvim_create_autocmd("ColorScheme", {
  callback = function()
    for _, group in ipairs({ "NeoTreeNormal", "NeoTreeNormalNC", "NeoTreeEndOfBuffer" }) do
      vim.api.nvim_set_hl(0, group, { bg = "NONE" })
    end
  end,
})

-- Apply the dark/light colorscheme chosen with `theme` (see lua/theme_switcher/)
pcall(function() require("theme_switcher").setup() end)

-- Re-indent Ruby files on save (same as gg=G; uses the treesitter indentexpr set above).
-- Needed because the Rails omakase rubocop config disables all indentation cops,
-- so conform's rubocop pass never fixes indentation.
vim.api.nvim_create_autocmd("BufWritePre", {
  callback = function(args)
    if vim.bo[args.buf].filetype ~= "ruby" then return end
    local view = vim.fn.winsaveview()
    vim.cmd("silent keepjumps normal! gg=G")
    vim.fn.winrestview(view)
  end,
})

-- Key mappings
-- Map jj to Escape in insert mode
vim.keymap.set("i", "jj", "<Esc>", { noremap = true, silent = true })

-- Better window navigation
vim.keymap.set("n", "<C-h>", "<C-w>h", { noremap = true, silent = true })
vim.keymap.set("n", "<C-j>", "<C-w>j", { noremap = true, silent = true })
vim.keymap.set("n", "<C-k>", "<C-w>k", { noremap = true, silent = true })
vim.keymap.set("n", "<C-l>", "<C-w>l", { noremap = true, silent = true })

-- Buffer navigation
vim.keymap.set("n", "<S-l>", ":bnext<CR>", { noremap = true, silent = true })
vim.keymap.set("n", "<S-h>", ":bprevious<CR>", { noremap = true, silent = true })

-- Quick save and quit
vim.keymap.set("n", "<leader>w", ":w<CR>", { noremap = true, silent = true })
vim.keymap.set("n", "<leader>q", ":q<CR>", { noremap = true, silent = true })

-- No highlight search
vim.keymap.set("n", "<leader>h", ":nohlsearch<CR>", { noremap = true, silent = true })

-- Move text up and down
vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv", { noremap = true, silent = true })
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv", { noremap = true, silent = true })

-- Keep cursor centered when scrolling
vim.keymap.set("n", "<C-d>", "<C-d>zz", { noremap = true, silent = true })
vim.keymap.set("n", "<C-u>", "<C-u>zz", { noremap = true, silent = true })

