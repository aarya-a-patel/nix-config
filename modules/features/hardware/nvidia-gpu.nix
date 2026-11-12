{
  config,
  inputs,
  ...
}: let
  flake = config.flake;
in {
  config = {
    flake.wrappers.btop-cuda = {
      lib,
      pkgs,
      ...
    }: {
      imports = [inputs.nix-wrapper-modules.wrapperModules.btop];

      package = lib.mkOverride 900 pkgs.btop-cuda;
      settings.vim_mode = lib.mkDefault true;
    };

    flake.modules.nixos.nvidia-gpu = {
      config,
      lib,
      pkgs,
      ...
    }: let
      packages = flake.packages.${pkgs.stdenv.hostPlatform.system};
    in {
      imports = [
        inputs.hardware.nixosModules.common-gpu-nvidia-nonprime
      ];

      home-manager.users.aaryap = {
        programs.btop.package = packages.btop-cuda;
      };

      hardware.graphics.enable = true;
      boot.kernelParams = ["nvidia.NVreg_UsePageAttributeTable=1"];
      aaryap.steamosOptimizations.gameModeSession = lib.mkForce false;

      systemd.services."systemd-suspend".serviceConfig.Environment = ''"SYSTEMD_SLEEP_FREEZE_USER_SESSIONS=false"'';

      hardware.nvidia = {
        modesetting.enable = true;
        powerManagement.enable = true;
        powerManagement.finegrained = false;
        open = true;
        nvidiaSettings = true;
        package = config.boot.kernelPackages.nvidiaPackages.stable;
      };

      environment.systemPackages = [
        (pkgs.opencode.overrideAttrs (old:
          lib.optionalAttrs (old.version == "2.2.5") {
            # Backport Nixpkgs' platform-specific dependency hash until the next input update.
            node_modules = old.node_modules.overrideAttrs {
              outputHash = "sha256-prx9dX7kUvs/E3zopkaPk5LXh3xJAy5sZeum/W8L7cA=";
            };
          }))
      ];
    };
  };
}
