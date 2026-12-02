{ ... }:
{
  flake.nixosModules.common-journald =
    { ... }:
    {
      services.journald.settings.Journal.SystemMaxUse = "500M";
    };
}
