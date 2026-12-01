{config,pkgs,inputs,...}:{
  imports =[
  ./common.nix
  ./desktop/noctalia.nix
  # ./desktop/mango.nix
  ./terminal/terminals.nix
  # TEMP: disable Strata module so nixos-install does not build it
  # ./applications/strata.nix
  ./applications/umbriel.nix
  ];

  sh4dow.themeBackend = "noctalia";
}
