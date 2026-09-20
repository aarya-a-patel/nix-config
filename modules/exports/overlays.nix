{inputs, ...}: {
  config = {
    flake.overlays.stable-packages = final: prev: {
      gnome-network-displays = prev.gnome-network-displays.overrideAttrs (old: {
        patches =
          (old.patches or [])
          ++ [
            ./patches/gnome-network-displays-stop-error-recursion.patch
          ];
      });

      stable = import inputs.nixpkgs-stable {
        system = final.stdenv.hostPlatform.system;
        config.allowUnfree = true;
      };
    };
  };
}
