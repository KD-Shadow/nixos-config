return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function() end,
    },
  },
  {
    "RRethy/base16-nvim",
    -- enabled= false,
    config = function()
      if vim.env.NVIM_MATTE == "1" then
        pcall(vim.cmd, "colorscheme matte")
      elseif pcall(require, "matugen") then
        require("matugen").setup()
        vim.g.colors_name = "matugen"
      elseif not pcall(vim.cmd, "colorscheme tokyonight") then
        pcall(vim.cmd, "colorscheme habamax")
      end
    end,
  },
}
