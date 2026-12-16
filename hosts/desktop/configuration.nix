{ self, inputs, ... }:
{
  flake.nixosConfigurations.desktop = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      self.nixosModules.desktop
      self.nixosModules.niri
    ];
  };

  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    {
      imports = [
        self.nixosModules.development
        self.nixosModules.nix-settings
        ./hardware-configuration.nix
      ];

      boot.loader.systemd-boot = {
        enable = true;
        configurationLimit = 5;
      };
      boot.loader.timeout = 0;
      boot.loader.efi.canTouchEfiVariables = true;
      boot.kernelPackages = pkgs.linuxPackages_latest;

      networking.hostName = "desktop";
      networking.networkmanager = {
        enable = true;
        # NetworkManager.conf [connection] expects the numeric bitmask (0x8 = magic packet).
        settings.connection."wifi.wake-on-wlan" = 8;
      };
      services.udev.extraRules = ''
        # Allow the Intel AX210 Wi-Fi card and its PCIe bridge chain to wake the desktop from sleep,
        # and keep them out of D3cold so the card stays powered for WoWLAN in S3.
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x8086", ATTR{device}=="0x2725", TEST=="power/wakeup", ATTR{power/wakeup}="enabled"
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x8086", ATTR{device}=="0x2725", TEST=="d3cold_allowed", ATTR{d3cold_allowed}="0"
        ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:02:06.0", ATTR{vendor}=="0x1022", ATTR{device}=="0x43b4", TEST=="power/wakeup", ATTR{power/wakeup}="enabled"
        ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:02:06.0", ATTR{vendor}=="0x1022", ATTR{device}=="0x43b4", TEST=="d3cold_allowed", ATTR{d3cold_allowed}="0"
        ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:01:00.2", ATTR{vendor}=="0x1022", ATTR{device}=="0x43b0", TEST=="power/wakeup", ATTR{power/wakeup}="enabled"
        ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:01:00.2", ATTR{vendor}=="0x1022", ATTR{device}=="0x43b0", TEST=="d3cold_allowed", ATTR{d3cold_allowed}="0"
        ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:00:01.3", ATTR{vendor}=="0x1022", ATTR{device}=="0x1483", TEST=="power/wakeup", ATTR{power/wakeup}="enabled"
        ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:00:01.3", ATTR{vendor}=="0x1022", ATTR{device}=="0x1483", TEST=="d3cold_allowed", ATTR{d3cold_allowed}="0"
      '';
      time.timeZone = "Europe/Berlin";
      i18n.defaultLocale = "en_US.UTF-8";
      i18n.extraLocaleSettings.LC_TIME = "de_DE.UTF-8";
      console.keyMap = "de";

      nixpkgs.config.allowUnfree = true;
      services.xserver.videoDrivers = [ "nvidia" ];
      hardware.graphics.enable = true;
      hardware.nvidia = {
        modesetting.enable = true;
        powerManagement.enable = true;
        open = false;
        package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
      };

      services.displayManager.noctalia-greeter.settings.user.default = "threated";
      fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];
      environment.sessionVariables.NIXOS_OZONE_WL = "1";
      services.gvfs.enable = true;
      hardware.bluetooth.enable = true;
      security.rtkit.enable = true;
      services.pipewire = {
        enable = true;
        alsa.enable = true;
        pulse.enable = true;
      };

      users.users.threated = {
        isNormalUser = true;
        extraGroups = [
          "networkmanager"
          "video"
          "wheel"
        ];
        packages = [
          pkgs.firefox
          pkgs.nautilus
          self.packages.${pkgs.stdenv.hostPlatform.system}.chrome
        ];
      };

      services.openssh.enable = false;
      services.tailscale = {
        enable = true;
        extraUpFlags = [
          "--login-server=https://headscale.threated.dedyn.io"
          "--ssh"
        ];
        extraSetFlags = [ "--ssh" ];
      };

      system.stateVersion = "26.11";
    };
}
