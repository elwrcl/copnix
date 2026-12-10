{ ... }:
{
  flake.homeModules.home-gh =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.gh ];
    };
}
