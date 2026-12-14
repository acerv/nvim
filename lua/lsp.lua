vim.g.lsp_servers = {
  ['clangd'] = {
    -- configuration based on kernel development
    -- https://github.com/x56Jason/nvim/tree/master
    cmd = {
      'clangd',
      '--header-insertion=never',
      '-j',
      tostring((vim.uv or vim.loop).available_parallelism()),
      '--completion-style=detailed',
      '--function-arg-placeholders',
      '--rename-file-limit=0',
      '--background-index',
      '--background-index-priority=normal',
      '--query-driver=/usr/bin/gcc*,/usr/bin/g++*,/bin/gcc*,/bin/g++*',
    },
    root_markers = {
      { 'compile_commands.json', 'compile_flags.txt', '.clangd' },
      { 'configure.ac', 'meson.build', '.git' },
      { 'CMakeLists.txt', 'Makefile' },
    },
    filetypes = { 'c', 'cpp', 'objc', 'objcpp' },
    before_init = function(init_params, config)
      local root = config.root_dir or vim.fn.getcwd()
      local flags = { '-I' .. root }

      for _, dir in ipairs { 'include', 'inc', 'src', 'lib', 'libs' } do
        local path = root .. '/' .. dir
        if vim.fn.isdirectory(path) == 1 then
          table.insert(flags, '-I' .. path)
        end
      end

      for _, parent in ipairs { 'lib', 'libs' } do
        local parent_path = root .. '/' .. parent
        if vim.fn.isdirectory(parent_path) == 1 then
          for name, entry_type in vim.fs.dir(parent_path) do
            if entry_type == 'directory' then
              local inc_path = parent_path .. '/' .. name .. '/include'
              if vim.fn.isdirectory(inc_path) == 1 then
                table.insert(flags, '-I' .. inc_path)
              end
            end
          end
        end
      end

      init_params.initializationOptions = vim.tbl_deep_extend('force', init_params.initializationOptions or {}, { fallbackFlags = flags })
    end,
  },
  ['yaml-language-server'] = {
    cmd = { 'yaml-language-server', '--stdio' },
    filetypes = { 'yaml' },
  },
  ['bash-language-server'] = {
    cmd = { 'bash-language-server', 'start' },
    filetypes = { 'bash', 'sh' },
  },
  ['json-lsp'] = {
    cmd = { 'vscode-json-language-server', '--stdio' },
    filetypes = { 'json', 'jsonc' },
  },
  ['perlnavigator'] = {
    cmd = { 'perlnavigator', '--stdio' },
    filetypes = { 'perl' },
  },
  ['pyrefly'] = {
    cmd = { 'pyrefly', 'lsp' },
    filetypes = { 'python' },
    root_markers = {
      'pyrefly.toml',
      'pyproject.toml',
      'setup.py',
      'setup.cfg',
      'requirements.txt',
      '.git',
    },
  },
  ['ruff'] = {
    cmd = { 'ruff', 'server' },
    filetypes = { 'python' },
    root_markers = {
      'pyproject.toml',
      'setup.py',
      'setup.cfg',
      'requirements.txt',
      '.git',
    },
  },
  ['rust-analyzer'] = {
    cmd = { 'rust-analyzer' },
    root_markers = {
      'rust-project.json',
      'Cargo.toml',
      '.git',
    },
    filetypes = { 'rust' },
    settings = {
      ['rust-analyzer'] = {
        cargo = {
          allFeatures = true,
        },
        checkOnSave = {
          command = 'clippy',
        },
        cachePriming = {
          enable = false,
        },
      },
    },
  },
  ['lua_ls'] = {
    cmd = { 'lua-language-server' },
    root_markers = {
      '.luarc.json',
      '.luarc.jsonc',
      '.luacheckrc',
      '.stylua.toml',
      'stylua.toml',
      'selene.toml',
      'selene.yml',
      '.git',
    },
    filetypes = { 'lua' },
    settings = {
      Lua = {
        completion = {
          callSnippet = 'Replace',
        },
      },
    },
  },
  ['marksman'] = {
    cmd = { 'marksman', 'server' },
    filetypes = { 'markdown' },
  },
  ['dockerfile-language-server'] = {
    cmd = { 'docker-langserver', '--stdio' },
    filetypes = { 'dockerfile' },
  },
}

for name, setup in pairs(vim.g.lsp_servers) do
  vim.lsp.config[name] = setup
  vim.lsp.enable(name)
end

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
  callback = function(event)
    local map = function(keys, func, desc, mode)
      mode = mode or 'n'
      vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
    end

    map('gd', function()
      Snacks.picker.lsp_definitions()
    end, 'Goto Definition')
    map('gr', function()
      Snacks.picker.lsp_references()
    end, 'Goto References')
    map('gI', function()
      Snacks.picker.lsp_implementations()
    end, 'Goto Implementation')
    map('gt', function()
      Snacks.picker.lsp_type_definitions()
    end, 'Goto to Definition Type')
    map('gD', function()
      Snacks.picker.lsp_declarations()
    end, 'Goto Declaration')
    map('<leader>ls', function()
      Snacks.picker.lsp_symbols()
    end, 'Document Symbols')
    map('<leader>ln', vim.lsp.buf.rename, 'Rename variable')
    map('<leader>la', vim.lsp.buf.code_action, 'Code Action', { 'n', 'x' })

    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint) then
      map('<leader>lh', function()
        vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf })
      end, 'Toggle Inlay Hints')
    end

    map('<leader>lx', function()
      vim.diagnostic.config {
        virtual_lines = not vim.diagnostic.config().virtual_lines,
      }
    end, 'Toggle Diagnostic Text')
  end,
})
