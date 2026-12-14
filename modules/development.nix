{ self, inputs, ... }:
{
  flake.nixosModules.development =
    { pkgs, ... }:
    let
      system = pkgs.stdenv.hostPlatform.system;
      wrapped = self.packages.${system};
    in
    {
      imports = [
        self.nixosModules.docker
        self.nixosModules.rustup
      ];

      programs.rustup-wild = {
        enable = true;
        user = "threated";
      };

      environment.sessionVariables = {
        EDITOR = "vim";
        PKG_CONFIG_PATH = "${pkgs.openssl.dev}/lib/pkgconfig";
      };
      environment.shells = [ wrapped.fish ];
      environment.systemPackages = with pkgs; [
        bat
        curl
        gh
        jq
        just
        ripgrep
        vim
        wl-clipboard
      ];

      users.users.threated = {
        shell = wrapped.fish;
        packages = with pkgs; [
          bun
          clang
          gdb
          neovim
          nodejs
          openssl.dev
          pkg-config
          zed-editor
          wrapped.fish
          wrapped.git
          wrapped.jj
          wrapped.wezterm
          inputs.codex-cli-nix.packages.${system}.default
          inputs.antigravity-nix.packages.${system}.google-antigravity
          inputs.antigravity-nix.packages.${system}.google-antigravity-cli
        ];
      };
    };
}
