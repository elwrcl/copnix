{ inputs, ... }:
{
  # telegram fork with system portal
  flake.nixosModules.desktop-ayugram =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        (inputs.ayugram-desktop.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
          qtWrapperArgs = (old.qtWrapperArgs or [ ]) ++ [
            "--set"
            "QT_QPA_PLATFORMTHEME"
            "xdgdesktopportal"
          ];
        }))
      ];
    };
}
