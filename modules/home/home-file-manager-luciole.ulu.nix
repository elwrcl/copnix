{ ... }:
{
  flake.homeModules.home-file-manager-luciole =
    { inputs, ... }:
    {
      imports = [ inputs.luciole.homeModules.default ];

      programs.luciole.enable = true;
    };
}
