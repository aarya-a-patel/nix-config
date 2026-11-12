{config, ...}: let
  flake = config.flake;
in {
  config.flake.modules.nixos.cosmic = {
    config,
    lib,
    pkgs,
    username,
    ...
  }: {
    services.desktopManager.cosmic.enable = true;

    # Keep fullscreen games composited to avoid NVIDIA scanout black screens.
    # https://github.com/pop-os/cosmic-comp/issues/2559
    environment.sessionVariables = lib.mkIf config.hardware.nvidia.modesetting.enable {
      COSMIC_DISABLE_DIRECT_SCANOUT = "1";
      COSMIC_DISABLE_OVERLAY_SCANOUT = "1";
    };

    xdg.portal = {
      config = {
        cosmic.default = ["cosmic" "gtk"];
        COSMIC.default = ["cosmic" "gtk"];
      };
    };

    environment.systemPackages = with pkgs; [
      cosmic-ext-applet-caffeine
      cosmic-ext-applet-external-monitor-brightness
      cosmic-ext-applet-privacy-indicator
      cosmic-ext-tweaks
    ];

    services.desktopManager.cosmic.showExcludedPkgsWarning = false;
    home-manager.users.${username}.imports = [
      flake.modules.homeManager.cosmic
    ];
    home-manager.sharedModules = [
      ({...}: {
        services.polkit-gnome.enable = true;
      })
    ];
  };
}
