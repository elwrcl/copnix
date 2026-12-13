{ ... }:
{
  flake.nixosModules.desktop-display-kmscon =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      kmscon = config.services.kmscon;
      ly = config.services.displayManager.ly;
      mkKeyValue =
        k: v: if lib.isBool v then (lib.optionalString (!v) "no-") + k else "${k}=${toString v}";
      configDir = pkgs.writeTextFile {
        name = "kmscon-ly-config";
        destination = "/kmscon.conf";
        text = lib.generators.toKeyValue { inherit mkKeyValue; } (
          lib.filterAttrs (_: v: v != null) kmscon.config
        );
      };
    in
    {
      assertions = [
        {
          assertion = kmscon.enable && ly.enable;
          message = "desktop-display-kmscon needs services.kmscon and services.displayManager.ly enabled.";
        }
      ];
      services.displayManager.ly.package = pkgs.ly.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace src/main.zig --replace-fail \
            'const lock_state = interop.getLockState() catch |err| {' \
            'if (state.use_kmscon_vt) {
                  self.update_fn = null;
                  return;
              }
              const lock_state = interop.getLockState() catch |err| {'
        '';
      });

      services.displayManager.generic.execCmd = lib.mkForce (
        lib.concatStringsSep " " [
          "exec ${lib.getExe kmscon.package}"
          "--configdir ${configDir}"
          "--vt=tty${toString ly.settings.tty}"
          "--login --"
          "/run/current-system/sw/bin/ly --use-kmscon-vt"
        ]
      );

      systemd.services.display-manager.environment.XKB_CONFIG_ROOT = config.services.xserver.xkb.dir;
    };
}
