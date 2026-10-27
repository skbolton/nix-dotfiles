let
  kittySchemes = {
    embark = ../../modules/home/embark-theme/kitty-embark.conf;
    dev-null = ../../modules/home/dev-null-theme/kitty-dev-null.conf;
    evergloom = ../../modules/home/evergloom-theme/kitty-evergloom.conf;
    inspired = ../../modules/home/kitty/themes/inspired-github.conf;
  };

  paletteFor =
    self: system:
    let
      configurations = self.nixosConfigurations;
    in
    if configurations ? ${system} then
      configurations.${system}.config.delta.theme.palette
    else
      throw "getKittyPalette: no NixOS configuration named '${system}'";

  schemeFor =
    self: system:
    let
      palette = paletteFor self system;
    in
    kittySchemes.${palette} or (throw "getKittyPalette: no kitty colorscheme for palette '${palette}'");
in
{
  getKittyPalette = schemeFor;
}
