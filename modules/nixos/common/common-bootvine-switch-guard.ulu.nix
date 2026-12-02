{ ... }:
{
  flake.nixosModules.common-bootvine-switch-guard =
    { pkgs, ... }:
    let
      marker = "/run/bootvine-boot-done";
    in
    {
      systemd.services.bootvine.unitConfig.ConditionPathExists = "!${marker}";
      systemd.services.bootvine-boot-done = {
        description = "Mark boot as finished for bootvine";
        wantedBy = [ "multi-user.target" ];
        after = [ "multi-user.target" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${pkgs.coreutils}/bin/touch ${marker}";
        };
      };
    };
}
