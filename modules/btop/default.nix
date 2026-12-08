{ pkgs, config, ... }:

let
  btopTheme = pkgs.replaceVars ./system.theme {
    base00 = "#${config.colorScheme.palette.base00}";
    base03 = "#${config.colorScheme.palette.base03}";
    base05 = "#${config.colorScheme.palette.base05}";
    base06 = "#${config.colorScheme.palette.base06}";
    base0C = "#${config.colorScheme.palette.base0C}";
    base0D = "#${config.colorScheme.palette.base0D}";
    base0F = "#${config.colorScheme.palette.base0F}";

  };
in
{
  programs.btop = {
    enable = true;
    # Add /run/opengl-driver/lib to the RUNPATH so btop's runtime
    # dlopen("libnvidia-ml.so.1") finds the NVIDIA driver libs on NixOS.
    # (nixpkgs' cudaSupport flag only pulls in autoAddDriverRunpath.)
    package = pkgs.btop.override { cudaSupport = true; };
    settings = {
      color_theme = "system";
      enable_gpu = true;
      shown_boxes = "proc cpu mem net gpu0";
    };
  };

  xdg.configFile."btop/themes/system.theme".source = btopTheme.out;
}
