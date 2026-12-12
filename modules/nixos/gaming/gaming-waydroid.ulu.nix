{ ... }:
{
  flake.nixosModules.gaming-waydroid =
    { pkgs, ... }:
    {
      virtualisation.waydroid = {
        enable = true;
        package = pkgs.waydroid.override { withNftables = true; };
      };
      networking.firewall.trustedInterfaces = [ "waydroid0" ];

      environment.systemPackages = [ pkgs.wl-clipboard ];
    };
}
