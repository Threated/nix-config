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
      # Use the default LTS kernel for compatibility with nvidiaPackages.legacy_580.
      boot.kernelPackages = pkgs.linuxPackages;

      networking.hostName = "desktop";
      networking.networkmanager.enable = true;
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
