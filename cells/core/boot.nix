_: {
  config.my.branches.base.nixosModules = [
    (
      { lib, pkgs, ... }:
      {
        boot = {
          supportedFilesystems = [ "btrfs" ];
          kernelPackages = pkgs.linuxPackages_latest;
          loader = {
            grub = {
              enable = true;
              efiSupport = true;
              efiInstallAsRemovable = true;
              useOSProber = false;
              configurationLimit = 5;
              memtest86.enable = pkgs.stdenv.hostPlatform.isx86;
              # Standard firmware/power utilities after OS entries and Memtest86+.
              extraEntries = lib.mkAfter ''
                if [ "$grub_platform" = "efi" ]; then
                  menuentry "UEFI Firmware Settings" --class efi --id uefi-firmware {
                    fwsetup
                  }
                fi
                menuentry "Reboot" --class restart --id reboot {
                  reboot
                }
                menuentry "Shut Down" --class shutdown --id shutdown {
                  halt
                }
              '';
              mirroredBoots = [
                {
                  path = "/boot/efi";
                  efiSysMountPoint = "/boot/efi";
                  devices = [ "nodev" ];
                }
              ];
            };
            efi = {
              canTouchEfiVariables = false;
              efiSysMountPoint = "/boot/efi";
            };
            timeout = 3;
          };
          kernelParams = [
            "quiet"
            "splash"
          ];
          consoleLogLevel = 0;
        };

        services.journald.settings.Journal = {
          SystemMaxUse = "200M";
          RuntimeMaxUse = "200M";
        };
      }
    )
  ];
}
