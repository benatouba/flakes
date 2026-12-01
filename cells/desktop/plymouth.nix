{
  config,
  inputs,
  ...
}:
let
  theme = config.my.theme;
in
{
  config.my.branches.desktop.nixosModules = [
    inputs.catppuccin.nixosModules.default
    {
      boot = {
        plymouth.enable = true;
        # core/boot.nix already sets quiet, splash, and consoleLogLevel = 0.
        kernelParams = [ "udev.log_level=3" ];
      };

      catppuccin = {
        enable = true;
        autoEnable = false;
        inherit (theme) flavor accent;
        grub.enable = true;
        plymouth.enable = true;
      };
    }
  ];
}
