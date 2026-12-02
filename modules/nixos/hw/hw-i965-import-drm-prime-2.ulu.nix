{ ... }:
{
  flake.nixosModules.hw-i965-import-drm-prime-2 =
    { ... }:
    let
      patch = ./i965-import-drm-prime-2.patch;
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
