{ ... }:
{
  flake.homeModules.home-godot =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.godot ];
    };
}
