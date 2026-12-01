{ lib, ... }:
{
  config.my.hosts.thinkpad.nixosModules = [
    (
      { config, ... }:
      let
        cfg = config.services.btu-eduroam;
        identityKey = "eduroam/identity";
        passwordKey = "eduroam/password";
        envFile = "btu-eduroam.env";
      in
      {
        options.services.btu-eduroam.enable = lib.mkEnableOption "BTU Cottbus-Senftenberg eduroam (PEAP/MSCHAPv2)";

        config = lib.mkIf cfg.enable {
          # Login (loginname@b-tu.de) and password live in the private sops file;
          # validateSopsFiles fails the build if either key is missing.
          sops.secrets = {
            ${identityKey}.sopsFile = config.sops.defaultSopsFile;
            ${passwordKey}.sopsFile = config.sops.defaultSopsFile;
          };

          # Single-quoted so systemd's EnvironmentFile parser keeps the value
          # literal. The password must not contain ' or \ (the NM keyfile format
          # treats \ as an escape).
          sops.templates.${envFile} = {
            mode = "0400";
            content = ''
              EDUROAM_IDENTITY='${config.sops.placeholder.${identityKey}}'
              EDUROAM_PASSWORD='${config.sops.placeholder.${passwordKey}}'
            '';
            restartUnits = [ "NetworkManager-ensure-profiles.service" ];
          };

          # The rendered profile goes to /run/NetworkManager/system-connections
          # (tmpfs, 0600) and is regenerated on every boot, so nothing needs to
          # be persisted and no secret reaches the Nix store.
          networking.networkmanager.ensureProfiles = {
            environmentFiles = [ config.sops.templates.${envFile}.path ];
            profiles.eduroam = {
              connection = {
                id = "eduroam";
                type = "wifi";
                autoconnect = true;
              };
              wifi = {
                mode = "infrastructure";
                ssid = "eduroam";
              };
              wifi-security.key-mgmt = "wpa-eap";
              # Settings from the BTU IKMZ Linux guide: PEAPv0 + MSCHAPv2.
              "802-1x" = {
                eap = "peap";
                phase1-peapver = "0";
                phase2-auth = "mschapv2";
                identity = "$EDUROAM_IDENTITY";
                password = "$EDUROAM_PASSWORD";
                # Outer identity crosses every RADIUS proxy unencrypted.
                anonymous-identity = "anonymous@b-tu.de";
                # BTU's WLAN root CA (HARICA TLS ECC Root CA 2021), from
                # https://www-docs.b-tu.de/it-services/public/Zertifikate/WLAN/root-ca-bundle.pem
                # SHA-256 fingerprint 3F:99:CC:47:4A:CF:CE:4D:FE:D5:87:94:66:5E:47:8D:
                # 15:47:73:9F:2E:78:0F:1B:B4:CA:9B:13:30:97:D4:01, valid until 2045.
                ca-cert = "${./btu-eduroam-ca.pem}";
                # HARICA certifies arbitrary domains, so pinning the CA alone would
                # let any HARICA customer impersonate the RADIUS server and harvest
                # MSCHAPv2 hashes. Only accept server certificates under b-tu.de.
                domain-suffix-match = "b-tu.de";
              };
              ipv4.method = "auto";
              ipv6 = {
                method = "auto";
                addr-gen-mode = "stable-privacy";
              };
            };
          };
        };
      }
    )
  ];
}
