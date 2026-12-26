return {
  {
    "ahmedkhalf/project.nvim",
    event = "VeryLazy",
    config = function()
      -- Neovim 0.11+ removed vim.lsp.buf_get_clients, but project.nvim (last
      -- released in 2023) still calls it from its BufEnter handler.
      if not vim.lsp.buf_get_clients then
        vim.lsp.buf_get_clients = function(bufnr)
          return vim.lsp.get_clients({ bufnr = bufnr or 0 })
        end
      end
      require("project_nvim").setup({
        detection_methods = { "lsp", "pattern" },
        patterns = { ".git", "Cargo.toml", "package.json", "pyproject.toml", ".python-version" },
        silent_chdir = true,
        scope_chdir = "global",
      })
    end,
    keys = {
      {
        "<leader>fp",
        function()
          local history = require("project_nvim").get_recent_projects()
          Snacks.picker.pick({
            title = "Projects",
            items = vim.tbl_map(function(p)
              return { text = p, file = p }
            end, history),
            format = "file",
            confirm = function(picker, item)
              picker:close()
              vim.cmd.cd(item.text)
              Snacks.picker.files({ cwd = item.text })
            end,
          })
        end,
        desc = "Find Projects",
      },
    },
  },
}
