{ inputs, ... }:
{
  flake.nixosModules.desktop-portal-luciole =
    { pkgs, ... }:
    {
      xdg.portal = {
        extraPortals = [ inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default ];
        config.niri."org.freedesktop.impl.portal.FileChooser" = [
          "luciole"
          "gnome"
        ];
      };
    };
}
