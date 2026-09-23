-- Read the docs: https://www.lunarvim.org/docs/configuration
-- Video Tutorials: https://www.youtube.com/watch?v=sFA9kX-Ud_c&list=PLhoH5vyxr6QqGu0i7tt_XoVK9v-KvZ3m6
-- Forum: https://www.reddit.com/r/lunarvim/
-- Discord: https://discord.com/invite/Xb9B4Ny
-- Language utilities {
lvim.builtin.treesitter.auto_install = false
lvim.builtin.treesitter.ensure_installed = {
  "bash",
  "lua",
  "json",
  "rust",
  "yaml",
  "ocaml",
  "haskell",
  "c",
  "html",
  "typescript",
  "vimdoc",
  "luadoc",
  "vim",
  "python",
}
lvim.builtin.autopairs.active = false
-- extra parser for ASL {
local parser_config = require "nvim-treesitter.parsers".get_parser_configs()
parser_config.asl = {
  install_info = {
    url = "/Users/yuxliu01/dev/asl.nvim",   -- local path or git repo
    files = { "src/parser.c" },             -- note that some parsers also require src/scanner.c or src/scanner.cc
    -- optional entries:
    branch = "master",                      -- default branch in case of git repo if different from master
    generate_requires_npm = false,          -- if stand-alone parser without npm dependencies
    requires_generate_from_grammar = false, -- if folder contains pre-generated src/parser.c
  },
  filetype = "asl",                         -- if filetype does not match the parser name
}
-- }
-- extra parser for rocq {
parser_config.rocq = {
  install_info = {
    url = '/Users/yuxliu01/dev/tree-sitter-rocq', -- recompiled with ABI 14
    files = { "src/parser.c" },                   -- note that some parsers also require src/scanner.c or src/scanner.cc
    -- optional entries:
    -- branch = 'develop',                                    -- only needed if different from default branch
    -- location = 'parser',                                   -- only needed if the parser is in subdirectory of a "monorepo"
    -- generate = true,                                       -- only needed if repo does not contain pre-generated `src/parser.c`
    -- generate_from_json = false,                            -- only needed if repo does not contain `src/grammar.json` either
    queries = 'queries/rocq', -- also install queries from given directory
  },
  filetype = "coq",
}
-- }
lvim.builtin.treesitter.indent.enable = false
vim.list_extend(lvim.lsp.automatic_configuration.skipped_servers,
  {
    "ocamllsp",
    "rust-analyzer",
    "coq_lsp",
  })
-- coq-lsp is supplied by the active Nix/direnv environment.  Keep Mason from
-- trying to install its own copy if an ftplugin requests this server.
table.insert(lvim.lsp.installer.setup.automatic_installation.exclude, "coq_lsp")
lvim.format_on_save = {
  enabled = true,
  pattern = "*re,*.ml,*.iml,*.mli,dune,*.lua,*.lean,*.nix,*.hs,*.rs,*.cc,*.ts,*.html,*js,*py",
}

vim.filetype.add({
  extension = {
    iml = "ocaml",
    re = "ocaml",
    asl = "asl",
    cat = "cat",
    litmus = "litmus",
  },
})

-- override ocamlformat for iml files
vim.api.nvim_create_autocmd({
  "BufReadPre",
  "BufRead",
  "BufEnter",
  "BufNewFile",
  "BufNew",
}, {
  pattern = { "*.iml" },
  callback = function()
    -- options
    if not vim.api.nvim_win_get_option(0, "diff") then
      vim.opt.foldmethod = "indent"
    end

    -- ocamllsp extra arg
    local null_ls = require("null-ls")
    local sources = {
      null_ls.builtins.formatting.ocamlformat.with({
        extra_args = { "--impl" },
      })
    }
    null_ls.setup({ sources = sources })
  end,
})

-- override ocamlformat for reason files
vim.api.nvim_create_autocmd({
  "BufReadPre",
  "BufRead",
  "BufEnter",
  "BufNewFile",
  "BufNew",
}, {
  pattern = { "*.re" },
  callback = function()
    local null_ls = require("null-ls")
    local refmt = {
      name      = "refmt",
      method    = null_ls.methods.FORMATTING,
      filetypes = { "ocaml" },
      generator = null_ls.formatter({
        command = "refmt",
        args = {},
        to_stdin = true,
      }),
    }
    null_ls.register(refmt)
  end,
})

vim.api.nvim_create_autocmd({
  "BufReadPre",
  "BufRead",
  "BufEnter",
  "BufNewFile",
  "BufNew",
}, {
  pattern = { "*.ts,*.html,*.js" },
  callback = function()
    -- options
    if not vim.api.nvim_win_get_option(0, "diff") then
      vim.opt.foldmethod = "indent"
    end

    -- ocamllsp extra arg
    local null_ls = require("null-ls")
    local sources = { null_ls.builtins.formatting.prettier }
    null_ls.setup({ sources = sources })
  end,
})

-- Do not preselect the LSP completion
lvim.builtin.cmp.preselect = require "cmp.types.cmp".PreselectMode.None

-- }

-- Key bindings {

--typos for save and quit {

---Add an alias to a 0-argument command
---@param alias string
---@param cmd function
local add_alias_to_cmd = function(alias, cmd)
  vim.api.nvim_create_user_command(alias,
    function(_)
      cmd()
    end,
    { nargs = 0 })
end
add_alias_to_cmd("WQ", vim.cmd.wq)
add_alias_to_cmd("Wq", vim.cmd.wq)
add_alias_to_cmd("W", vim.cmd.w)
add_alias_to_cmd("Q", vim.cmd.q)
add_alias_to_cmd("X", vim.cmd.x)
add_alias_to_cmd("Xa", vim.cmd.xa)
-- }

-- toggleterminal {
lvim.keys.term_mode["<C-t><C-n>"] = "<C-\\><C-n>"
-- }

-- which_key {
lvim.builtin.which_key.mappings["j"] = {
  name = "Hop",
  f = { "<cmd>HopChar1<cr>", "HopChar1" },
  j = { "<cmd>HopVertical<cr>", "HopVertical" },
  k = { "<cmd>HopVertical<cr>", "HopVertical" },
  w = { "<cmd>HopWord<cr>", "HopWord" },
}

lvim.builtin.which_key.mappings.b.d = {
  "<cmd>bdelete<cr>", "Close Buffer",
}

lvim.builtin.which_key.mappings.s.d = {
  ":Telescope live_grep search_dirs=",
  "Telescope search directories"
}

lvim.builtin.which_key.mappings["h"] = {}

lvim.builtin.which_key.mappings.h.h = {
  "<cmd>noh<cr>", "No highlight",
}

lvim.builtin.which_key.mappings.h.w = {
  "<cmd>set nonumber <bar> set signcolumn=no<cr>",
  "Writing mode",
}

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup("my.lsp", {}),
  callback = function(args)
    local client = assert(vim.lsp.get_client_by_id(args.data.client_id))
    if client.supports_method('textDocument/typeDefinition') then
      lvim.lsp.buffer_mappings.normal_mode["gy"] = {
        require 'telescope.builtin'.lsp_type_definitions,
        -- vim.lsp.buf.type_definition {},
        "Goto type definitions",
      }
    end
  end
})

-- }

-- }

-- Appearance {
lvim.colorscheme = "monokai_pro"
lvim.autocommands = {
  {
    { "ColorScheme" },
    {
      pattern = "*",
      callback = function()
        -- adjust type hint colors
        local monokai = require('monokai')
        local palette = monokai.pro
        vim.api.nvim_set_hl(0, "LspCodeLens", { fg = palette.grey, bg = palette.base2 })
      end,
    },
  },
}

-- add trailing spaces and mixed indent warnings
-- https://github.com/nvim-lualine/lualine.nvim/wiki/Component-snippets#mixed-indent
local components = require("lvim.core.lualine.components")
lvim.builtin.lualine.sections.lualine_y = {
  components.location,
  function()
    local space = vim.fn.search([[\s\+$]], 'nwc')
    return space ~= 0 and "TW:" .. space or ""
  end,
  function()
    local space_pat = [[\v^ +]]
    local tab_pat = [[\v^\t+]]
    local space_indent = vim.fn.search(space_pat, 'nwc')
    local tab_indent = vim.fn.search(tab_pat, 'nwc')
    local mixed = (space_indent > 0 and tab_indent > 0)
    local mixed_same_line
    if not mixed then
      mixed_same_line = vim.fn.search([[\v^(\t+ | +\t)]], 'nwc')
      mixed = mixed_same_line > 0
    end
    if not mixed then return '' end
    if mixed_same_line ~= nil and mixed_same_line > 0 then
      return 'MI:' .. mixed_same_line
    end
    local space_indent_cnt = vim.fn.searchcount({ pattern = space_pat, max_count = 1e3 }).total
    local tab_indent_cnt = vim.fn.searchcount({ pattern = tab_pat, max_count = 1e3 }).total
    if space_indent_cnt > tab_indent_cnt then
      return 'MI:' .. tab_indent
    else
      return 'MI:' .. space_indent
    end
  end,
}

-- }

-- Additional plugins
lvim.plugins = {
  { "nvim-neotest/nvim-nio" },
  {
    "kylechui/nvim-surround",
    version = "*", -- Use for stability; omit to use `main` branch for the latest features
    event = "VeryLazy",
    config = function()
      require("nvim-surround").setup({
        -- Configuration here, or leave empty to use defaults
      })
    end
  },
  "tpope/vim-unimpaired",
  "tpope/vim-fugitive",
  "tpope/vim-dispatch",
  "radenling/vim-dispatch-neovim",
  {
    "Julian/lean.nvim",
    event = { "BufReadPre *.lean", "BufNewFile *.lean" },

    dependencies = {
      "neovim/nvim-lspconfig",
      "nvim-lua/plenary.nvim",
      -- you also will likely want nvim-cmp or some completion engine
    },
    opts = {
      mappings = true,
      lsp = {
        on_attach = require("lvim.lsp").common_on_attach,
        on_init = require("lvim.lsp").common_on_init,
        on_exit = require("lvim.lsp").common_on_exit,
        capabilities = function()
          local capabilities = require("lvim.lsp").common_capabilities()
          -- https://gitlab.com/mrossinek/dotfiles/-/commit/8f5919d685e4c26ce0ea44b93673db9985c335f9
          -- https://github.com/neovim/neovim/pull/23190
          -- https://github.com/neovim/neovim/issues/23291
          capabilities.workspace.didChangeWatchedFiles.dynamicRegistration = false
          return capabilities
        end,
      },
    },
  },
  {
    "tanvirtin/monokai.nvim",
    config = function() require("monokai").setup {} end
  },
  {
    "simrat39/rust-tools.nvim",
    -- https://github.com/LunarVim/starter.lvim/blob/fdc38b5f4d95f81707f0606b49a444f9b93adf62/config.lua
    config = function()
      require("rust-tools").setup {
        tools = {
          executor = require("rust-tools/executors").termopen, -- can be quickfix or termopen
          reload_workspace_from_cargo_toml = true,
          runnables = {
            use_telescope = true,
          },
          inlay_hints = {
            auto = true,
            only_current_line = false,
            show_parameter_hints = false,
            parameter_hints_prefix = "<-",
            other_hints_prefix = "=>",
            max_len_align = false,
            max_len_align_padding = 1,
            right_align = false,
            right_align_padding = 7,
            highlight = "Comment",
          },
          hover_actions = {
            border = "rounded",
          },
          on_initialized = function()
            vim.api.nvim_create_autocmd({ "BufWritePost", "BufEnter", "CursorHold", "InsertLeave" }, {
              pattern = { "*.rs" },
              callback = function()
                local _, _ = pcall(vim.lsp.codelens.refresh)
              end,
            })
          end,
        },
        -- dap = {
        --   -- adapter= codelldb_adapter,
        --   adapter = require("rust-tools.dap").get_codelldb_adapter(codelldb_path, liblldb_path),
        -- },
        server = {
          on_attach = function(client, bufnr)
            require("lvim.lsp").common_on_attach(client, bufnr)
            local rt = require "rust-tools"
            vim.keymap.set("n", "K", rt.hover_actions.hover_actions, { buffer = bufnr })
          end,

          capabilities = require("lvim.lsp").common_capabilities(),
          settings = {
            ["rust-analyzer"] = {
              lens = {
                enable = true,
              },
              checkOnSave = {
                enable = true,
                command = "clippy",
              },
            },
          },
        },
      }
    end
  },
  {
    "phaazon/hop.nvim",
    branch = "v2", -- optional but strongly recommended
    config = function()
      -- you can configure Hop the way you like here; see :h hop-config
      require "hop".setup()
    end
  },
  {
    "johmsalas/text-case.nvim",
    keys = "ga",
    config = function()
      require("textcase").setup {}
    end
  },
  {
    "whonore/Coqtail",
    init = function()
      -- This checkout has a Dune project for the extracted OCaml code, but the
      -- Rocq sources are configured by _CoqProject/_RocqProject.
      vim.g.coqtail_build_system = "prefer-coqproject"

      -- use custom indent, see ./after/ftplugin/coq.lua
      vim.g.coqtail_noindent = 1
    end,
  }
}

-- nvim options {
vim.opt.wrap = true
vim.opt.wildmenu = true -- visual autocomplete for command menu
vim.opt.wildmode = "longest:full,full"
vim.opt.textwidth = 80

-- do not wrap in insert mode
vim.api.nvim_create_autocmd({
  "BufReadPre",
  "BufEnter",
  "BufNewFile",
  "BufNew",
}, {
  command = "setlocal formatoptions=jroql",
})

local is_cmp_single_buffer = true
-- toggle auto completion from all buffers
-- https://github.com/LunarVim/LunarVim/issues/4204
-- also https://github.com/hrsh7th/nvim-cmp/discussions/670
-- since setting lvim.builtin.cmp.sources doesn't reload cmp
local toggle_cmp_all_buffers = function()
  local cmp = require('cmp')
  local config = cmp.get_config()
  local new_sources = vim.tbl_filter(function(source)
    return source.name ~= "buffer"
  end, config.sources)
  if is_cmp_single_buffer then
    vim.list_extend(new_sources, {
      {
        name = "buffer",
        priority_weight = 50,
        max_item_count = 5,
        option = {
          keyword_length = 2,
          get_bufnrs = function()
            return vim.api.nvim_list_bufs()
          end
        }
      },
    })
  else
    vim.list_extend(new_sources, {
      {
        name = "buffer",
        option = {
        }
      },
    })
  end
  config.sources = new_sources
  cmp.setup(config)
end
vim.api.nvim_create_user_command("CmpToggleAllBuffers", toggle_cmp_all_buffers, {})

-- folding {
-- use treesitter folding
if not vim.api.nvim_win_get_option(0, "diff") then
  vim.opt.foldmethod = "expr"
  vim.opt.foldexpr = "nvim_treesitter#foldexpr()"

  -- do not fold by default
  vim.opt.foldenable = false
end
-- }

-- }
