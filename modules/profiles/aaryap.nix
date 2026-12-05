{
  config,
  inputs,
  ...
}: let
  flake = config.flake;
in {
  config.flake.modules.homeManager.aaryap = {
    config,
    lib,
    pkgs,
    ...
  }: let
    packages = flake.packages.${pkgs.stdenv.hostPlatform.system};
  in {
    imports = [
      flake.modules.homeManager.shell
      flake.modules.homeManager.shell-extra
      flake.modules.homeManager.shell-ai
      flake.modules.homeManager.nvim
      flake.modules.homeManager.browsers
      inputs.zen-browser.homeModules.beta
    ];

    nixpkgs = {
      overlays = [
        flake.overlays.stable-packages
        inputs.nur.overlays.default
      ];
      config.allowUnfree = true;
    };

    home = {
      username = "aaryap";
      homeDirectory = "/home/aaryap";
      sessionVariables = {
        SDL_GAMECONTROLLER_IGNORE_DEVICES = "0x04d8/0xeed3";
        SDL_HIDAPI_IGNORE_DEVICES = "0x04d8/0xeed3";
      };
    };

    programs.wezterm = {
      enable = true;
      package = pkgs.wezterm;
      enableZshIntegration = true;
      enableBashIntegration = true;
      extraConfig = builtins.readFile ../_assets/wezterm/wezterm.lua;
    };

    programs.ghostty = {
      enable = true;
      enableZshIntegration = true;
      enableBashIntegration = true;
      installVimSyntax = true;
      installBatSyntax = true;
    };

    programs.kitty = {
      enable = true;
      package = packages.kitty;
      enableGitIntegration = true;
      shellIntegration = {
        mode = "";
        enableZshIntegration = true;
        enableBashIntegration = true;
      };
    };

    programs.zen-browser.unwrappedPackage = packages.zen-stable.override {
      inherit (config.programs.zen-browser) policies enablePrivateDesktopEntry;
    };

    # Helium uses Chromium's component hint to locate the separately packaged CDM.
    xdg.configFile."net.imput.helium/WidevineCdm/latest-component-updated-widevine-cdm".text = builtins.toJSON {
      Path = "${pkgs.widevine-cdm}/share/google/chrome/WidevineCdm";
    };

    xdg.mimeApps.defaultApplications = let
      browser = "zen-stable.desktop";
    in {
      "text/html" = lib.mkForce browser;
      "x-scheme-handler/http" = lib.mkForce browser;
      "x-scheme-handler/https" = lib.mkForce browser;
      "x-scheme-handler/about" = lib.mkForce browser;
      "x-scheme-handler/unknown" = lib.mkForce browser;
    };

    home.packages = with pkgs; [
      vlc
      vesktop
      zed-editor
      thunderbird
      (prismlauncher.override {
        jdks = [
          temurin-bin-25
          temurin-bin-21
          temurin-bin-8
          temurin-bin-17
        ];
      })
      input-leap
      sshfs
      gnome-network-displays
      libreoffice-qt
      wike
      localsend
      drawio
      inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.helium
      packages.mouseless-click
      packages.waywallen
    ];

    xdg.configFile."autostart/org.waywallen.waywallen.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Waywallen
      Exec=waywallen
      Terminal=false
      X-GNOME-Autostart-enabled=true
    '';

    programs.vscode = {
      enable = true;
      profiles.default = {
        extensions = with pkgs.vscode-extensions; [
          rocq-prover.vsrocq
          (pkgs.vscode-utils.extensionFromVscodeMarketplace {
            name = "vscode-helix-emulation";
            publisher = "jasew";
            version = "0.7.0";
            sha256 = "sha256-gYyIVnXG9Atmik0c1FsRKO2idFnufwl26nOiH3DYPLY=";
          })
        ];
        userSettings = {
          "extensions.experimental.affinity"."jasew.vscode-helix-emulation" = 1;
          "helixKeymap.toggleRelativeLineNumbers" = true;
        };
      };
    };

    programs.home-manager.enable = true;
    services.easyeffects = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      enable = true;
      preset = "microphone-voice";
      extraPresets.microphone-noise-reduction.input = {
        blocklist = [];
        plugins_order = ["rnnoise#0"];
        "rnnoise#0" = {
          bypass = false;
          "enable-vad" = false;
          "input-gain" = 0.0;
          "model-path" = "";
          "output-gain" = 0.0;
          release = 20.0;
          "vad-thres" = 50.0;
          wet = 0.0;
        };
      };
      extraPresets.microphone-voice.input = {
        blocklist = [];
        plugins_order = ["rnnoise#0" "filter#0" "compressor#0" "limiter#0"];
        "rnnoise#0" =
          config.services.easyeffects.extraPresets.microphone-noise-reduction.input."rnnoise#0"
          // {"enable-vad" = true;};
        "filter#0" = {
          bypass = false;
          type = "High-pass";
          mode = "BWC (BT)";
          "equal-mode" = "IIR";
          slope = "x1";
          decramp = "Off";
          frequency = 80.0;
        };
        "compressor#0" = {
          bypass = false;
          mode = "Downward";
          threshold = -18.0;
          ratio = 2.0;
          attack = 10.0;
          release = 120.0;
          knee = -6.0;
          makeup = 2.0;
          "hpf-mode" = "Off";
          "lpf-mode" = "Off";
          sidechain = {
            type = "Feed-forward";
            mode = "RMS";
            source = "Middle";
            "stereo-split-source" = "Left/Right";
          };
        };
        "limiter#0" = {
          bypass = false;
          mode = "Herm Thin";
          oversampling = "None";
          dithering = "None";
          "sidechain-type" = "Internal";
          "gain-boost" = false;
          threshold = -1.0;
          lookahead = 5.0;
          attack = 5.0;
          release = 20.0;
        };
      };
    };
    services.tailscale-systray.enable = pkgs.stdenv.hostPlatform.isLinux;
    systemd.user.startServices = "sd-switch";
    home.stateVersion = "25.05";
    manual.manpages.enable = false;
  };

  config.flake.homeConfigurations."aaryap@nixos" = flake.lib.mkHomeConfiguration {
    system = "x86_64-linux";
    profile = "aaryap";
  };
}
