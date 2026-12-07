{ self, inputs, ... }:
{
  flake.nixosModules.development =
    { pkgs, ... }:
    let
      system = pkgs.stdenv.hostPlatform.system;
      wrapped = self.packages.${system};
      dockerOnPodman = pkgs.symlinkJoin {
        name = "docker-on-podman";
        paths = [ pkgs.docker-client ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram "$out/bin/docker" \
            --run 'export DOCKER_HOST="''${DOCKER_HOST:-unix://''${XDG_RUNTIME_DIR:-/run/user/$UID}/podman/podman.sock}"'
        '';
        meta.mainProgram = "docker";
      };
    in
    {
      imports = [ self.nixosModules.rustup ];

      virtualisation.podman.enable = true;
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
        dockerOnPodman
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
