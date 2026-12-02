{ ... }:
{
  flake.nixosModules.hw-btrfs-journal-nocow =
    { ... }:
    {
      # journald files are rewritten in place; copy-on-write on btrfs fragments
      # them badly. +C only applies to files created after the flag is set.
      systemd.tmpfiles.rules = [ "h /var/log/journal - - - - +C" ];
    };
}
