{ ... }:
{
  flake.nixosModules.hw-i965-encode-ip-period =
    { ... }:
    let
      patch = ./i965-encode-ip-period-zero.patch;
      addPatch =
        pkg:
        pkg.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [ patch ];
        });
    in
    {
      nixpkgs.overlays = [
        (_final: prev: {
          intel-vaapi-driver = addPatch prev.intel-vaapi-driver;
        })
      ];
    };
}
