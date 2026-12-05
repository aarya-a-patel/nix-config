{
  config,
  inputs,
  ...
}: let
  flake = config.flake;
in {
  config.flake.nixosConfigurations.aap-nix-desktop = flake.lib.mkNixosConfiguration {
    hostname = "aap-nix-desktop";
    username = "aaryap";
    homeProfile = "aaryap";
    modules = [
      ({
        lib,
        pkgs,
        ...
      }: {
        imports =
          (with inputs.hardware.nixosModules; [
            common-cpu-amd
            common-cpu-amd-pstate
            common-cpu-amd-zenpower
            common-pc-ssd
          ])
          ++ [
            flake.modules.nixos.cosmic
            flake.modules.nixos.hyprland-env
            flake.modules.nixos.nvidia-gpu
            flake.modules.nixos.binary-cache
            ../../machines/desktop/hardware-configuration.nix
          ];

        networking.hostName = "aap-nix-desktop";
        # Run the desktop audio graph at the ALC897 headphone DAC's maximum rate.
        services.pipewire.extraConfig.pipewire."92-screen-share-stability"."context.properties" = {
          "default.clock.rate" = lib.mkForce 192000;
          "default.clock.allowed-rates" = lib.mkForce [192000];
        };
        # Expose both connected NVIDIA displays as independent stereo sinks.
        environment.etc."alsa-card-profile/desktop-hdmi.conf".text = ''
          [General]
          auto-profiles = yes

          [Mapping hdmi-stereo]
          description = C32JG5x
          device-strings = hdmi:%f
          paths-output = hdmi-output-0
          channel-map = left,right
          direction = output

          [Mapping hdmi-stereo-extra1]
          description = MSI G2422C
          device-strings = hdmi:%f,1
          paths-output = hdmi-output-1
          channel-map = left,right
          direction = output

          [Profile output:dual-hdmi]
          description = Both monitors (stereo)
          output-mappings = hdmi-stereo hdmi-stereo-extra1
          priority = 10000
        '';
        services.pipewire.wireplumber.extraConfig."51-desktop-hdmi" = {
          "monitor.alsa.rules" = [
            {
              matches = [{"device.name" = "alsa_card.pci-0000_01_00.1";}];
              actions.update-props."device.profile-set" = "/etc/alsa-card-profile/desktop-hdmi.conf";
            }
          ];
        };
        xdg.portal.extraPortals = lib.mkForce (with pkgs; [
          xdg-desktop-portal-gtk
          xdg-desktop-portal-cosmic
          xdg-desktop-portal-hyprland
        ]);
        nix.settings.system-features = ["gccarch-znver5"];
        aaryap.boot = {
          useCachyKernel = true;
          cachyKernelVariant = "linuxPackages-cachyos-lts-x86_64-v4";
        };
        aaryap.workloads = {
          podman = true;
        };
        aaryap.steamosOptimizations.enable = true;

        security.protectKernelImage = false;
        # Work around AMD-Vi NVMe IO_PAGE_FAULT boot instability while keeping IOMMU available.
        boot.kernelParams = ["iommu=pt"];
        boot.resumeDevice = "/dev/disk/by-label/swap";
        fileSystems."/mnt/data-two" = {
          device = "/dev/disk/by-uuid/EE78A7EF78A7B4AD";
          fsType = "ntfs3";
          options = ["rw" "nofail" "uid=1000" "gid=100" "umask=022" "x-systemd.device-timeout=10s"];
        };
        systemd.sleep.settings.Sleep = {
          AllowSuspend = false;
          AllowHibernation = false;
          AllowHybridSleep = false;
          AllowSuspendThenHibernate = false;
        };
        swapDevices = [
          {
            device = "/dev/disk/by-label/swap";
            priority = 1;
          }
        ];

        system.stateVersion = "25.11";
      })
    ];
  };
}
