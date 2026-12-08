{
  config,
  host,
  lib,
  pkgs,
  user,
  inputs,
  ...
}:

{
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  documentation = {
    enable = true;
    man.enable = true;
    dev.enable = true;
  };

  nix.settings = {
    experimental-features = [
      # Not sure if this is still needed
      "nix-command"
      "flakes"
    ];

    substituters = [
      "https://cache.nixos-cuda.org"
    ];
    trusted-public-keys = [
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
    ];
  };

  nixpkgs.overlays = [
    inputs.nix-cachyos-kernel.overlays.pinned
  ];

  security.pki.caCertificateBlacklist = [
    "Comodo AAA Services root"
    # "emSign ECC Root CA - G3"
  ];

  nix = {
    package = pkgs.lixPackageSets.stable.lix;
    registry.nixpkgs.flake = inputs.nixpkgs;
    nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];
    channel.enable = false;

    settings = {
      max-jobs = "auto";
      cores = 0;
      trusted-users = [
        user
      ];
    };

    daemonCPUSchedPolicy = "batch";
    daemonIOSchedClass = "best-effort";
    daemonIOSchedPriority = 7;
  };

  users.users."${user}" = {
    isNormalUser = true;
    description = "";
    shell = pkgs.zsh;
    extraGroups = [
      "networkmanager"
      "wheel"
      "libvirtd"
      "dialout"
      "plugdev"
      "podman"
      "docker"
    ];

    # GPG authentication subkey (0xC1672829), exported with:
    #   gpg --export-ssh-key 0x718CE018D826D164
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDiTUrfaLhqJw7FQuaChPlaf2bxeWet1m9IS6uZW1m0T shieldscoen@gmail.com"
    ];
  };

  environment.variables = {
    EDITOR = "nvim";
    VISUAL = "code";
    NVD_BACKEND = "direct";
    NIXOS_OZONE_WL = "1";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
  };

  fonts = {
    packages = with pkgs; [
      nerd-fonts.fira-code
      nerd-fonts.noto
      nerd-fonts.overpass
    ];

    fontconfig = {
      enable = true;
      defaultFonts = {
        emoji = [ "Noto Emoji" ];
      };
    };
    enableDefaultPackages = true;
  };

  hardware = {
    bluetooth = {
      enable = true;
      powerOnBoot = true;
      package = pkgs.bluez-experimental;
      settings.Policy.AutoEnable = "true";
      settings.General.Enable = "Source,Sink,Media,Socket";
    };
  };

  networking = {
    networkmanager.enable = true;
    hostName = host;
    nftables.enable = false;
  };

  services = {
    fwupd.enable = true;
    automatic-timezoned.enable = true;
    geoclue2 = {
      enable = true;
      geoProviderUrl = "https://location.services.mozilla.com/v1/geolocate?key=geoclue";
    };
    xserver = {
      xkb = {
        layout = "us";
        variant = "";
      };
    };

    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      jack.enable = true;
      wireplumber.enable = true;
    };

    gnome.gnome-keyring.enable = true;
    pcscd.enable = true;
    fstrim.enable = true;
  };

  security = {
    rtkit.enable = true; # Need for pipewire
    polkit.enable = true;
    pam.services.gdm.enableGnomeKeyring = true;

    # Unlock the GPG keyring at login by handing ly's login password to
    # gpg-agent (the login and GPG passphrases are the same). ly sets
    # useDefaultRules = false, so the built-in `gnupg` PAM option is ignored
    # and the rules have to be appended to its stack explicitly.
    pam.services.ly.rules = lib.mkIf config.services.displayManager.ly.enable {
      auth.gnupg = {
        control = "optional";
        modulePath = "${pkgs.pam_gnupg}/lib/security/pam_gnupg.so";
        # Delay the handoff until the session phase, when XDG_RUNTIME_DIR
        # and the user manager (pam_systemd) are available.
        settings.store-only = true;
        order = config.security.pam.services.ly.rules.auth.login.order + 10;
      };
      session.gnupg = {
        control = "optional";
        modulePath = "${pkgs.pam_gnupg}/lib/security/pam_gnupg.so";
        order = config.security.pam.services.ly.rules.session.login.order + 10;
      };
    };
  };

  programs.zsh = {
    enable = true;
  };

  # System-wide gpg-agent with SSH support. This provides SSH_AUTH_SOCK for
  # non-Home-Manager sessions (TTY/SSH logins) and exposes the GPG
  # authentication subkey as an SSH key. Do not also enable
  # `programs.ssh.startAgent`; the two agents conflict.
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
    pinentryPackage = pkgs.pinentry-curses;
  };

  environment.systemPackages = with pkgs; [
    nix-output-monitor
    man-pages
    man-pages-posix

    sbctl # Secure boot
  ];

  xdg.mime.defaultApplications = {
    "image/jpeg" = "org.gnome.gThumb.desktop";
    "image/png" = "org.gnome.gThumb.desktop";
    "image/gif" = "org.gnome.gThumb.desktop";
    "image/webp" = "org.gnome.gThumb.desktop";
    "image/bmp" = "org.gnome.gThumb.desktop";
    "image/tiff" = "org.gnome.gThumb.desktop";
    "image/svg+xml" = "org.gnome.gThumb.desktop";
  };

  boot = {
    loader = {
      systemd-boot.enable = lib.mkDefault true;
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };
    };

    kernelPackages = lib.mkDefault pkgs.linuxPackages_latest; # Use vanilla kernel by default
  };

  # Enable grable collection of the nix store to decrease disk usage
  nix.gc = {
    automatic = true;
    dates = "weekly";
    randomizedDelaySec = "1h";
    options = "--delete-older-than 30d";
  };

  nix.settings.auto-optimise-store = false;

  system.stateVersion = "25.05"; # Don't change unless changelog says to
}
