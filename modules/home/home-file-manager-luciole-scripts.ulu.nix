{ ... }:
{
  flake.homeModules.home-file-manager-luciole-scripts =
    { config, lib, ... }:
    let
      inherit (lib) listToAttrs replaceStrings;
      toShell = replaceStrings [ "%F" "%f" ] [ ''"$@"'' ''"''${1:-$PWD}"'' ];
      label = a: if a ? submenu then "${a.submenu}: ${a.name}" else a.name;
    in
    {
      xdg.dataFile = listToAttrs (
        map (a: {
          name = "luciole/scripts/${label a}";
          value = {
            executable = true;
            text = ''
              #!/bin/sh
              exec ${toShell a.command}
            '';
          };
        }) config.elars.fileManager.actions
      );
    };
}
