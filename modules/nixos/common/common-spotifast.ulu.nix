{ ... }:
{
  flake.nixosModules.common-spotifast =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.spotifast ];
    };
}
