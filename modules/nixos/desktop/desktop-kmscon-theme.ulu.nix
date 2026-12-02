{ ... }:
{
  flake.nixosModules.desktop-kmscon-theme =
    { config, lib, ... }:
    let
      theme = config.home-manager.users.elars.elars.theme;
      p = theme.palette;
      rgb = hex: lib.concatMapStringsSep "," toString (theme.hexToRgb hex);
    in
    {
      services.kmscon.config = {
        palette = "custom";
        palette-background = rgb p.base00;
        palette-foreground = rgb p.base05;
        palette-black = rgb p.base00;
        palette-red = rgb p.base08;
        palette-green = rgb p.base0B;
        palette-yellow = rgb p.base0A;
        palette-blue = rgb p.base0D;
        palette-magenta = rgb p.base0E;
        palette-cyan = rgb p.base0C;
        palette-light-grey = rgb p.base05;
        palette-dark-grey = rgb p.base03;
        palette-light-red = rgb p.base08;
        palette-light-green = rgb p.base0B;
        palette-light-yellow = rgb p.base09;
        palette-light-blue = rgb p.base0D;
        palette-light-magenta = rgb p.base0E;
        palette-light-cyan = rgb p.base0C;
        palette-white = rgb p.base07;
      };
    };
}
