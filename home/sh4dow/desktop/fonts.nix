{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    ttf-bitstream-vera
    dejavu_fonts

    jetbrains-mono
    iosevka
    nerd-fonts.jetbrains-mono
    nerd-fonts.caskaydia-mono
    nerd-fonts.fira-code
    maple-mono.NF
    nerd-fonts.iosevka-term-slab 

    liberation_ttf

    adwaita-fonts
    cantarell-fonts

    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
  ];
}
