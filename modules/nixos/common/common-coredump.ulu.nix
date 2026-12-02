{ ... }:
{
  flake.nixosModules.common-coredump =
    { ... }:
    {
      systemd.coredump.settings.Coredump.MaxUse = "1G";
    };
}
