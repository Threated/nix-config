{ ... }:
{
  # Docker CLI (with buildx and compose) talking to the rootless podman user socket.
  flake.nixosModules.docker =
    { pkgs, ... }:
    let
      # Builds default to podman's built-in builder (Buildah) through the Docker API.
      # Podman has no embedded BuildKit, so with BuildKit buildx would run it in a
      # moby/buildkit container, keep a second layer cache there and load every
      # image back as a tarball. Run with DOCKER_BUILDKIT=1 for BuildKit-only
      # features such as multi-platform builds or SSH forwarding.
      dockerOnPodman = pkgs.symlinkJoin {
        name = "docker-on-podman";
        paths = [ pkgs.docker-client ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram "$out/bin/docker" \
            --run 'export DOCKER_HOST="''${DOCKER_HOST:-unix://''${XDG_RUNTIME_DIR:-/run/user/$UID}/podman/podman.sock}"' \
            --run 'export DOCKER_BUILDKIT="''${DOCKER_BUILDKIT:-0}"'
        '';
        meta.mainProgram = "docker";
      };
    in
    {
      # Also enables the user podman.socket and sets catatonit as the container init,
      # which compose and buildx's BuildKit container use.
      virtualisation.podman.enable = true;
      environment.systemPackages = [ dockerOnPodman ];

      # Health checks and `docker exec` (which buildx uses to drive BuildKit) on
      # containers created through the Docker API lower oom_score_adj, and
      # unprivileged processes can't go below the floor that user@.service sets
      # (100 by default), so they fail with
      # "crun: write to /proc/self/oom_score_adj: Permission denied".
      # Lower the floor to 0 and run the API service there.
      systemd.services."user@".serviceConfig.OOMScoreAdjust = 0;
      systemd.user.services.podman.serviceConfig.OOMScoreAdjust = 0;
    };
}
