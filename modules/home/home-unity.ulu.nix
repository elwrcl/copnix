{ ... }:
{
  flake.homeModules.home-unity =
    { pkgs, ... }:
    {
      home.packages = [
        (pkgs.unityhub.override {
          extraLibs = ps: [
            (ps.ncurses.override {
              withTermlib = true;
              unicodeSupport = false;
            })
          ];
        })
      ];
    };
}
