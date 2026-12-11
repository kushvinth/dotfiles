{
  flake.modules.nixos.desktop = {
    imports = [
      ./_hyprland/default.nix
      ./_hyprland/sddm.nix
      ./_hyprland/intel.nix
    ];
  };
}
