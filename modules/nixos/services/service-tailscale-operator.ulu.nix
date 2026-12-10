{ ... }:
{
  flake.nixosModules.service-tailscale-operator =
    { ... }:
    {
      services.tailscale.extraSetFlags = [ "--operator=elars" ];
    };
}
