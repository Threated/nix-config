{ ... }:
{
  flake.nixosModules.rpi = { config, pkgs, ... }:
    let
      wakeDesktop = pkgs.writeShellApplication {
        name = "wake-desktop";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.gawk
          pkgs.iproute2
          pkgs.wakeonlan
          config.services.tailscale.package
        ];
        text = ''
          mac="8c:b8:7e:f8:67:0e"
          peer="desktop"
          wait_for_peer=true

          case "''${1:-}" in
            --no-wait) wait_for_peer=false ;;
            "") ;;
            *)
              echo "Usage: wake-desktop [--no-wait]" >&2
              exit 2
              ;;
          esac

          broadcast="$(ip -4 -o addr show dev eth0 | awk '{for (i = 1; i <= NF; i++) if ($i == "brd" && !found) { print $(i + 1); found = 1 }}')"
          broadcast="''${broadcast:-255.255.255.255}"

          wakeonlan -i "$broadcast" "$mac"

          if [ "$wait_for_peer" = false ]; then
            exit 0
          fi

          echo "Waiting for $peer on Tailscale..."
          for ((i = 1; i <= 30; i++)); do
            if tailscale ping --c 1 --timeout 2s "$peer" >/dev/null 2>&1; then
              echo "$peer is awake and reachable on Tailscale."
              exit 0
            fi
            if ((i % 5 == 0)); then
              wakeonlan -i "$broadcast" "$mac" >/dev/null
            fi
            sleep 1
          done

          echo "Timed out waiting for $peer on Tailscale." >&2
          exit 1
        '';
      };
    in
    {
      environment.systemPackages = [ wakeDesktop ];
    };
}
