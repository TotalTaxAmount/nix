{ config, pkgs, user, ... }:

let
  clientAddress = "10.1.10.20";
  dataDir = "/home/compute/jimbo_data";

  cluster = {
    region = "global";
    datacenter = "homelab";
    serverAddress = "10.1.10.219";
  };
in
{
  services.nomad = {
    enable = true;
    enableDocker = true;
    dropPrivileges = false;
    extraPackages = [ pkgs.cni-plugins ];

    package = pkgs.callPackage ../../packages/nomad-bin.nix { };

    extraSettingsPaths = [
      (pkgs.writeText "nomad-client-volumes.hcl" ''
        client {
          host_volume "compute-data" {
            path = "${dataDir}"
            read_only = false
          }
          host_volume "nix-store" {
            path = "/nix/store"
            read_only = true
          }
        }
      '')
    ];

    settings = {
      name = config.networking.hostName;
      inherit (cluster) region datacenter;
      data_dir = "/var/lib/nomad";
      bind_addr = clientAddress;

      server.enabled = false;

      telemetry = {
        publish_allocation_metrics = true;
        publish_node_metrics = true;
      };

      client = {
        enabled = true;
        servers = [ "${cluster.serverAddress}:4647" ];
        node_pool = "default";
        node_class = "compute";
        default_ineligible = false;

        cni_path = "${pkgs.cni-plugins}/bin";
        options."driver.allowlist" = "exec,docker";

        reserved = {
          memory = 8192;
        };
      };
    };
  };

  virtualisation.docker = {
    enable = true;
    daemon.settings = {
      insecure-registries = [ "10.1.10.111:5000" ];
    };
  };

  users.groups.compute.gid = 2000;

  users.users.compute = {
    isNormalUser = true;
    uid = 2000;
    group = "compute";
    home = "/home/compute";
    createHome = true;
    homeMode = "0750";
    hashedPassword = "!";
  };

  users.users.${user}.extraGroups = [ "compute" "docker" ];

  systemd.tmpfiles.rules = [
    "d /home/compute 0750 compute compute - -"
    "d ${dataDir} 2770 compute compute - -"
    "d ${dataDir}/jimbo 2770 compute compute - -"
  ];

  systemd.services.nomad.unitConfig.RequiresMountsFor = [ dataDir ];
  systemd.services.nomad.serviceConfig.Delegate = true;

  networking.firewall.allowedTCPPorts = [ 4646 4647 4648 ];
}
