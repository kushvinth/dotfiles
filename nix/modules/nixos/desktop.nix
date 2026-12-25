{ config, ... }:
{
  flake.modules.nixos.desktop = {
    imports = [
      config.flake.modules.nixos.pipewire
      ./_hyprland/default.nix
      ./_hyprland/sddm.nix
      ./_hyprland/intel.nix
    ];
  };
}
