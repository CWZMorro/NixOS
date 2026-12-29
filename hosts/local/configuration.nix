# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.resumeDevice = "/dev/disk/by-label/swap";
  # Limit boot entries and garbage collection
  boot.loader.systemd-boot.configurationLimit = 5;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };

  networking.hostName = "CielNixAzure"; # Define your hostname.

  # Configure network connections interactively with nmcli or nmtui.
  networking.networkmanager.enable = true;

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
  };
  nixpkgs.config.allowUnfree = true;

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      nvidia-vaapi-driver
    ];
  };
  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "nvidia";
    NVD_BACKEND = "direct";
  };
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;
    open = true;
    nvidiaSettings = true;
    # Workaround for NVIDIA/open-gpu-kernel-modules#1540 (CachyOS#2249 / PR#1542).
    # Remove once nixpkgs ships a fixed 620.x+ open module (NixOS/nixpkgs#602703).
    package =
      let
        base = config.boot.kernelPackages.nvidiaPackages.stable;
      in
      base
      // {
        open = base.open.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [
            ./nvidia-open-620-dma-mapping-fix.patch
          ];
        });
      };
  };

  # Enable GNOME Keyring
  services.gnome.gnome-keyring.enable = true;

  #Storage optimization
  nix.settings.auto-optimise-store = true;

  # Set your time zone.
  time.timeZone = "America/Edmonton";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  # i18n.defaultLocale = "en_US.UTF-8";
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkb.options in tty.
  # };

  # Enable login manager
  services.xserver.enable = true;
  services.displayManager.gdm.enable = true;

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  # Enable sound.
  services.pipewire = {
    enable = true;
    pulse.enable = true;
    wireplumber.enable = true;
  };

  # Hardware Daemons
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-wlr
      xdg-desktop-portal-gtk
    ];
    config.common.default = "*";
  };

  # Enable bluetooth
  hardware.bluetooth.enable = true;

  # Enable asus specific services
  services.asusd = {
    enable = true;
  };

  # Fate mod: Tailscale, for the home server (log in once with `sudo tailscale up`)
  services.tailscale.enable = true;

  # Fate mod: lets the native libraries Gradle downloads for Minecraft (LWJGL) run
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      libGL
      vulkan-loader
      glfw
      openal
      libpulseaudio # client library only; PipeWire serves it
      alsa-lib
      libxkbcommon
      wayland
      libx11
      libxext
      libxrandr
      libxcursor
      libxi
      libxxf86vm
    ];
  };
  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Disable libinput software button debouncing for the Razer DeathAdder Essential (1532:006e)
  environment.etc."libinput/local-overrides.quirks".text = ''
    [Razer DeathAdder Essential Disable Debounce]
    MatchUdevType=mouse
    MatchBus=usb
    MatchVendor=0x1532
    MatchProduct=0x006E
    ModelBouncingKeys=1
  '';

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.cielnixazure = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "input"
    ]; # Enable ‘sudo’ for the user.
    initialPassword = "idk";
    #  packages = with pkgs; [
    #    tree
    #  ];
  };

  programs.firefox.enable = true;
  programs.niri.enable = true;
  programs.steam.enable = true;
  programs.steam.extraCompatPackages = [ inputs.proton-cachyos.packages.x86_64-linux.default ];

  # Enable Thunar file manager
  programs.thunar = {
    enable = true;
    plugins = with pkgs; [
      thunar-volman
    ];
  };
  services.gvfs.enable = true; # Support for Trash, mounting, and network drives
  services.tumbler.enable = true; # Support for image thumbnails

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    git
    asusctl # CLI tool to control battery
    libsecret # Secret service library
    gparted # Fate mod: partition editor, for the partition plan
    # XXMI runs outside SteamRT and needs Wine's X11 and font libraries in the launcher FHS.
    # Use XRandR on Xwayland: enabling XF86VidMode aborts this Proton helper.
    (inputs.twintail.packages.${pkgs.stdenv.hostPlatform.system}.default.override (old: {
      targetPkgs = p:
        old.targetPkgs p
        ++ (with p; [
          libx11
          libxext
          libxrandr
          libxcursor
          libxi
          libxinerama
          libxfixes
          libxrender
          libxcomposite
          freetype
          fontconfig
        ]);
    }))
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.11"; # Did you read the comment?

  # Mount shared partition
  fileSystems."/data" = { device = "/dev/disk/by-label/shared"; fsType = "ext4"; options = [ "nofail" ]; };

}
