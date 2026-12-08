{
  pkgs,
  config,
  lib,
  ...
}:

let

in
{

  networking.firewall.allowedUDPPorts = [
    51820 # Wireguard VPN
  ];
  networking.firewall.trustedInterfaces = [ "wg0" "wg0-fast" ];
  networking.wg-quick.interfaces = {
    wg0 = {
      address = [ "10.1.11.4/24" ];
      mtu = 1360;
      dns = [ "10.1.10.203" ];
      privateKeyFile = config.sops.secrets."wireguard/private_key".path;

      peers = [
        {
          publicKey = "kE24u6RmvQDkOT8JSgx7tHzkwkeRywh8ofA6NLel9z0=";
          allowedIPs = [ "0.0.0.0/0" ];
          endpoint = "wg.totaltax.dev:51820";
          persistentKeepalive = 25;
        }
      ];
    };

    wg0-fast = {
      address = [ "10.1.11.4/24" ];
      mtu = 1360;
      dns = [ "1.1.1.1" ];
      privateKeyFile = config.sops.secrets."wireguard/private_key".path;

      peers = [
        {
          publicKey = "kE24u6RmvQDkOT8JSgx7tHzkwkeRywh8ofA6NLel9z0=";
          allowedIPs = [ "10.1.11.0/24" "10.1.10.0/24" ];
          endpoint = "wg.totaltax.dev:51820";
          persistentKeepalive = 25;
        }
      ];
    };
  };

  systemd.services.wg-quick-wg0.wantedBy = lib.mkForce [ ];
  systemd.services.wg-quick-wg0.conflicts = [ "wg-quick-wg0-fast.service" ];
  systemd.services.wg-quick-wg0-fast.conflicts = [ "wg-quick-wg0.service" ];
}
