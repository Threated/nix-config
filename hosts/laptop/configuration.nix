{ self, inputs, ... }: {

  # This is your system configuration entry-point
  flake.nixosConfigurations.laptop = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      self.nixosModules.laptop
      self.nixosModules.niri
      self.nixosModules.rustup
    ];
  };

  # This is your configuration.nix, a place where you configure your system
  # You can place it in a separate file.
  flake.nixosModules.laptop = { pkgs, config, ... }: {
    imports = [
      self.nixosModules.nix-settings
      # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

    # Open the greeter directly.
    services.displayManager.noctalia-greeter.settings.user.default = "threated";

    # Bootloader.
    boot.loader.systemd-boot.enable = true;
    boot.loader.systemd-boot.configurationLimit = 5;
    boot.loader.efi.canTouchEfiVariables = true;

    # Persistent swap and resume configuration for hibernation.
    swapDevices = [
      {
        device = "/swapfile";
        size = 18432;
      }
    ];
    boot.resumeDevice = "/dev/disk/by-uuid/5c7f9599-da3d-4bc0-b1ef-3c1cd3430cd2";
    boot.kernelParams = [ "resume_offset=204433408" ];
    systemd.sleep.settings.Sleep.HibernateDelaySec = "1h";

    networking.hostName = "nixos"; # Define your hostname.
    # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

    # Enable networking
    networking.networkmanager.enable = true;

    virtualisation.podman.enable = true;

    # Set your time zone.
    time.timeZone = "Europe/Berlin";

    # Select internationalisation properties.
    i18n.defaultLocale = "en_US.UTF-8";

    i18n.extraLocaleSettings = {
      LC_ADDRESS = "de_DE.UTF-8";
      LC_IDENTIFICATION = "de_DE.UTF-8";
      LC_MEASUREMENT = "de_DE.UTF-8";
      LC_MONETARY = "de_DE.UTF-8";
      LC_NAME = "de_DE.UTF-8";
      LC_NUMERIC = "de_DE.UTF-8";
      LC_PAPER = "de_DE.UTF-8";
      LC_TELEPHONE = "de_DE.UTF-8";
      LC_TIME = "de_DE.UTF-8";
    };

    services.hardware.bolt.enable = true;
    console.keyMap = "de";

    environment.sessionVariables = {
      # If your cursor becomes invisible
      # WLR_NO_HARDWARE_CURSORS = "1";
      # Hint electron apps to use wayland
      NIXOS_OZONE_WL = "1";
      PKG_CONFIG_PATH = "${pkgs.openssl.dev}/lib/pkgconfig";
      EDITOR = "vim";
    };

    # Configure console keymap
    # console.keyMap = "de";
    fonts.packages = [
      #(pkgs.nerdfonts.override { fonts = [ "JetBrainsMono" ]; })
      (pkgs.nerd-fonts.jetbrains-mono)
    ];
    fonts.fontconfig.defaultFonts = {
      serif = [ "JetBrainsMono" ];
      sansSerif = [ "JetBrainsMono" ];
      monospace = [ "JetBrainsMono" ];
    };

    # Enable CUPS to print documents.
    services.printing.enable = true;

    # Enable removable-drive integration for Nautilus.
    services.gvfs.enable = true;

    # Keep the internal USB-attached Bluetooth controller ready so paired
    # input devices can reconnect promptly after boot and resume.
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
    services.udev.extraRules = ''
      ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="0bda", ATTR{idProduct}=="4852", TEST=="power/control", ATTR{power/control}="on"
    '';

    # Enable sound with pipewire.
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      # If you want to use JACK applications, uncomment this
      #jack.enable = true;

      # use the example session manager (no others are packaged yet so this is enabled by default,
      # no need to redefine it in your config for now)
      #media-session.enable = true;
    };

    # Enable touchpad support (enabled default in most desktopManager).
    # services.xserver.libinput.enable = true;

    # Define a user account. Don't forget to set a password with ‘passwd’.
    users.users.threated = {
      isNormalUser = true;
      description = "threated";
      extraGroups = [
        "networkmanager"
        "video"
        "wheel"
      ];
      shell = self.packages.${pkgs.stdenv.hostPlatform.system}.fish;
      packages = with pkgs; [
        firefox
        nautilus
        mission-center
        self.packages.${pkgs.stdenv.hostPlatform.system}.chrome
        discord
        openssl.dev
        pkg-config
        just
        nodejs
        clang
        jq
        zed-editor
        neovim
        inputs.codex-cli-nix.packages.${pkgs.stdenv.hostPlatform.system}.default
        inputs.antigravity-nix.packages.${pkgs.stdenv.hostPlatform.system}.google-antigravity
        inputs.antigravity-nix.packages.${pkgs.stdenv.hostPlatform.system}.google-antigravity-cli
        nil
        nixd
        gdb
        bun
        dolphin-emu
        vlc
        self.packages.${pkgs.stdenv.hostPlatform.system}.git
        self.packages.${pkgs.stdenv.hostPlatform.system}.jj
        self.packages.${pkgs.stdenv.hostPlatform.system}.wezterm
        self.packages.${pkgs.stdenv.hostPlatform.system}.fish
      ];
    };
    environment.shells = [ self.packages.${pkgs.stdenv.hostPlatform.system}.fish ];

    programs.rustup-wild = {
      enable = true;
      user = "threated";
    };

    # Allow unfree packages
    nixpkgs.config.allowUnfree = true;

    # List packages installed in system profile. To search, run:
    # $ nix search wget
    environment.systemPackages = with pkgs; [
      vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
      curl
      ripgrep
      bat
      gh
      wl-clipboard
    ];

    programs.steam.enable = true;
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
    # Tailscale setup
    # 1. Enable the service and the firewall
    services.tailscale.enable = true;
    services.tailscale.package = pkgs.tailscale;
    services.tailscale.useRoutingFeatures = "client";
    # Interactive enrollment (the selected server and identity persist in
    # /var/lib/tailscale across rebuilds and reboots):
    # sudo tailscale login --login-server=https://headscale.threated.dedyn.io --ssh
    # These flags also apply if authKeyFile is added for automatic enrollment.
    services.tailscale.extraUpFlags = [
      "--ssh"
      "--login-server=https://headscale.threated.dedyn.io"
    ];
    # The nftables backend creates NAT chains even for an ordinary VPN client.
    boot.kernelModules = [ "nft_chain_nat" ];

    networking.nftables.enable = true;
    networking.firewall = {
      enable = true;
      # Allow local development sites from devices on Wi-Fi.
      interfaces.wlo1.allowedTCPPorts = [ 3000 ];
      # Always allow traffic from your Tailscale network
      trustedInterfaces = [ "tailscale0" ];
      # Allow the Tailscale UDP port through the firewall
      allowedUDPPorts = [ config.services.tailscale.port ];
    };

    # 2. Force tailscaled to use nftables (Critical for clean nftables-only systems)
    # This avoids the "iptables-compat" translation layer issues.
    systemd.services.tailscaled.serviceConfig.Environment = [ "TS_DEBUG_FIREWALL_MODE=nftables" ];

    # 3. Optimization: Prevent systemd from waiting for network online
    # (Optional but recommended for faster boot with VPNs)
    systemd.network.wait-online.enable = false;
    boot.initrd.systemd.network.wait-online.enable = false;
    # Tailscale setup end

    # Open ports in the firewall.
    # networking.firewall.allowedTCPPorts = [ ... ];
    # networking.firewall.allowedUDPPorts = [ ... ];
    # Or disable the firewall altogether.
    # networking.firewall.enable = false;

    # This value determines the NixOS release from which the default
    # settings for stateful data, like file locations and database versions
    # on your system were taken. It‘s perfectly fine and recommended to leave
    # this value at the release version of the first install of this system.
    # Before changing this value read the documentation for this option
    # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
    system.stateVersion = "23.11"; # Did you read the comment?

  };

}
