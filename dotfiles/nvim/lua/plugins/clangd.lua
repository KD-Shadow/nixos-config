return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        clangd = {
          -- NixOS: use the system clangd. Mason's prebuilt clangd doesn't know
          -- Nix store include paths, which causes "stdio.h file not found".
          mason = false,
          cmd = {
            "/etc/profiles/per-user/sh4dow/bin/clangd",
            "--background-index",
            "--clang-tidy",
            "--header-insertion=iwyu",
            "--completion-style=detailed",
            "--function-arg-placeholders",
            "--fallback-style=llvm",
          },
        },
      },
    },
  },
}
