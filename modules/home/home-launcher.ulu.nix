{ ... }:
{
  flake.homeModules.home-launcher =
    { config, ... }:
    {
      xdg.dataFile."applications/com.nvidia.geforcenow.desktop".text = ''
        [Desktop Entry]
        Type=Application
        Version=1.0
        Name=GeForce NOW
        GenericName=Cloud Gaming
        Exec=${config.home.homeDirectory}/Projects/gnow/gnow
        Icon=com.nvidia.geforcenow
        Terminal=false
        Categories=Network;Game;
      '';
    };
}
