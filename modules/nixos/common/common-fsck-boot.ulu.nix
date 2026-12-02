{ ... }:
{
  flake.nixosModules.common-fsck-boot =
    { ... }:
    {
      # Extra boot entry that runs a full in-kernel bcachefs fsck on / while
      # mounting it. Online fsck skips check_inodes/check_dirents/
      # check_allocations, so orphaned data is only found here.
      # Boot it once from the systemd-boot menu, then reboot normally.
      specialisation.fsck.configuration = {
        system.nixos.tags = [ "fsck" ];
        fileSystems."/".options = [
          "fsck"
          "fix_errors=yes"
          "x-systemd.mount-timeout=infinity"
        ];
      };
    };
}
