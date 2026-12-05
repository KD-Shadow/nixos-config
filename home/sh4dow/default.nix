{config,pkgs,inputs,...}:{
  imports =[
  ./common.nix
  ./desktop/noctalia.nix
  # ./desktop/mango.nix
  ./terminal/terminals.nix
  ./applications/strata.nix
  ./applications/umbriel.nix
  ./applications/zapfast.nix
  ./applications/ytm-rs.nix
  ./applications/tubetui.nix
  ./applications/novel-reader.nix
  ./applications/manga-reader.nix
  ];

  sh4dow.themeBackend = "noctalia";
}
