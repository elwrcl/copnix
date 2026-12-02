{ ... }:
{
  flake.nixosModules.hw-btrfs-scrub =
    { ... }:
    {
      # Monthly checksum verification of the btrfs root device.
      services.btrfs.autoScrub = {
        enable = true;
        interval = "monthly";
        fileSystems = [ "/" ];
      };
    };
}
