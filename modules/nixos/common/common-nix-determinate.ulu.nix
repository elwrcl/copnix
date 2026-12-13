{ inputs, ... }:
{
  # Swap the system Nix for the Determinate Nix CLI "only cli part"
  flake.nixosModules.common-nix-determinate =
    { pkgs, ... }:
    {
      nix.package = inputs.determinate-nix.packages.${pkgs.stdenv.hostPlatform.system}.default;

      nix.settings = {
        eval-cores = 0;

        substituters = [ "https://install.determinate.systems" ];
        trusted-public-keys = [
          "cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM="
        ];
      };
    };
}
