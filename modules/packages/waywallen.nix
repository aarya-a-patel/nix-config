{config, ...}: let
  package = pkgs:
    pkgs.callPackage (
      {
        appimageTools,
        fetchurl,
        writeText,
      }: let
        pname = "waywallen";
        version = "0.6.0";

        src = fetchurl {
          url = "https://github.com/waywallen/waywallen/releases/download/v${version}/waywallen-${version}-x86_64.AppImage";
          hash = "sha256-0X4ZxnGrGWJpnqrfNIM9x1UVqL3G+nQoZJjgJVqzUf0=";
        };

        contents = appimageTools.extract {
          inherit pname version src;
        };

        desktopFile = writeText "org.waywallen.waywallen.desktop" ''
          [Desktop Entry]
          Type=Application
          Name=Waywallen
          GenericName=Wallpaper Manager
          Comment=Wallpaper Manager for Linux
          Exec=waywallen
          Icon=org.waywallen.waywallen
          Terminal=false
          Categories=Graphics;Qt;
          Keywords=wallpaper;pipewire;vulkan;
          StartupNotify=true
        '';
      in
        appimageTools.wrapType2 {
          inherit pname version src;

          extraInstallCommands = ''
            install -Dm444 ${desktopFile} "$out/share/applications/org.waywallen.waywallen.desktop"
            install -Dm444 ${contents}/usr/share/icons/hicolor/scalable/apps/org.waywallen.waywallen.svg \
              "$out/share/icons/hicolor/scalable/apps/org.waywallen.waywallen.svg"
          '';
        }
    ) {};

  openWallpaperEnginePlugin = pkgs:
    pkgs.callPackage (
      {
        alsa-lib,
        at-spi2-core,
        autoPatchelfHook,
        cairo,
        cups,
        dbus,
        expat,
        ffmpeg_7,
        fetchurl,
        fontconfig,
        freetype,
        glib,
        gtk3,
        lib,
        libdrm,
        libgbm,
        libGL,
        libpulseaudio,
        libva,
        libx11,
        libxcb,
        libxcomposite,
        libxdamage,
        libxext,
        libxfixes,
        libxkbcommon,
        libxrandr,
        libxrender,
        libXScrnSaver,
        lz4,
        patchelf,
        nspr,
        nss,
        pango,
        pkg-config,
        stdenv,
        systemd,
        vulkan-headers,
        vulkan-loader,
        wayland,
        zip,
        zlib,
        unzip,
      }: let
        version = "0.3.3";

        waywallenBridge = stdenv.mkDerivation {
          pname = "waywallen-bridge";
          version = "0.6.0";

          src = fetchurl {
            url = "https://github.com/waywallen/waywallen/archive/refs/tags/v0.6.0.tar.gz";
            hash = "sha256-LCfkLNDlcVy50oXcqkuJA1m9manAkbfXdNR2wM4dtE0=";
          };

          postUnpack = ''
            sourceRoot="$sourceRoot/bridge"
          '';

          nativeBuildInputs = [pkg-config];

          dontConfigure = true;
          buildPhase = ''
            runHook preBuild
            $CC -std=c99 -D_GNU_SOURCE -fPIC -shared -pthread \
              -Iinclude -Isrc $(pkg-config --cflags gbm) \
              src/bridge.c src/drm_fourcc.c src/ipc_v3.c src/probe_egl.c \
              src/probe_vk.c src/sync_release.c src/pool.c \
              src/pool_egl_gbm.c src/pool_vulkan.c \
              -Wl,--version-script=waywallen-bridge.map \
              -Wl,-soname,libwaywallen-bridge.so \
              $(pkg-config --libs gbm) -ldl -lm -o libwaywallen-bridge.so
            runHook postBuild
          '';

          installPhase = ''
            runHook preInstall
            install -Dm755 libwaywallen-bridge.so "$out/lib/libwaywallen-bridge.so"
            cp -R include "$out/include"
            runHook postInstall
          '';

          buildInputs = [
            libgbm
            libGL
            vulkan-headers
            vulkan-loader
          ];
        };
      in
        stdenv.mkDerivation {
          pname = "waywallen-open-wallpaper-engine-plugin";
          inherit version;

          src = fetchurl {
            url = "https://github.com/waywallen/open-wallpaper-engine/releases/download/v${version}/org.waywallen.open-wallpaper-engine-${version}-linux-x86_64.zip";
            hash = "sha256-CUTm9euwVlVVzul1bnhkPr9nhF2WK5oZk/zO96DNMOM=";
          };

          nativeBuildInputs = [
            autoPatchelfHook
            unzip
            patchelf
            pkg-config
            zip
          ];

          buildInputs = [
            alsa-lib
            at-spi2-core
            cairo
            cups
            dbus
            expat
            ffmpeg_7
            fontconfig
            freetype
            glib
            gtk3
            libdrm
            libgbm
            libGL
            libpulseaudio
            libva
            libx11
            libxcb
            libxcomposite
            libxdamage
            libxext
            libxfixes
            libxkbcommon
            libxrandr
            libxrender
            libXScrnSaver
            lz4
            nspr
            nss
            pango
            stdenv.cc.cc.lib
            systemd
            vulkan-headers
            vulkan-loader
            waywallenBridge
            wayland
            zlib
          ];

          sourceRoot = ".";
          dontConfigure = true;
          dontBuild = true;

          postPatch = ''
            substituteInPlace plugin.toml \
              --replace-fail 'default = 30,' 'default = 60,'
          '';

          installPhase = ''
            runHook preInstall
            mkdir -p "$out"
            cp -R bin lib i18n wallpaper_engine files.txt plugin.toml main.lua probe.lua "$out/"
            runHook postInstall
          '';

          preFixup = ''
            bundleWaywallenPlugin() {
              chmod -R u+w "$out"

              bundleLibDir="$out/lib/waywallen-open-wallpaper-engine"
              mkdir -p "$bundleLibDir"

              find "$out/bin" "$out/lib/weweb" -type f -print0 |
                while IFS= read -r -d "" elf; do
                  if isELF "$elf"; then
                    ldd "$elf" || true
                  fi
                done |
                sed -n \
                  -e 's/^[[:space:]]*[^[:space:]]\+[[:space:]]*=>[[:space:]]*\(\/nix\/store\/[^[:space:]]*\).*/\1/p' \
                  -e 's/^[[:space:]]*\(\/nix\/store\/[^[:space:]]*\)[[:space:]]*(.*/\1/p' |
                sort -u |
                while IFS= read -r libPath; do
                  case "$(basename "$libPath")" in
                    ld-linux-*|libc.so*|libdl.so*|libm.so*|libmvec.so*|libpthread.so*|librt.so*)
                      ;;
                    *)
                      target="$bundleLibDir/$(basename "$libPath")"
                      if [ ! -e "$target" ]; then
                        cp -L "$libPath" "$target"
                        chmod u+w "$target"
                      fi
                      ;;
                  esac
                done

              cp -fL ${lib.getLib vulkan-loader}/lib/libvulkan.so.1 "$bundleLibDir/libvulkan.so.1"
              cp -fL ${lib.getLib vulkan-loader}/lib/libvulkan.so "$bundleLibDir/libvulkan.so"
              chmod u+w "$bundleLibDir"/libvulkan.so*

              find "$bundleLibDir" -type f -print0 |
                while IFS= read -r -d "" elf; do
                  if isELF "$elf"; then
                    patchelf --set-rpath '$ORIGIN' "$elf"
                  fi
                done

              find "$out/bin" "$out/lib/weweb" -type f -print0 |
                while IFS= read -r -d "" elf; do
                  if isELF "$elf"; then
                    case "$elf" in
                      "$out"/lib/weweb/*)
                        patchelf --set-rpath '$ORIGIN/../waywallen-open-wallpaper-engine:$ORIGIN' "$elf"
                        ;;
                      *)
                        patchelf --set-rpath '$ORIGIN/../lib/waywallen-open-wallpaper-engine' "$elf"
                        ;;
                    esac
                  fi
                done

              find "$bundleLibDir" -type f -printf '%P\n' |
                sort |
                sed 's#^#lib/waywallen-open-wallpaper-engine/#' >> "$out/files.txt"

              mkdir -p "$out/share/waywallen/plugins"
              pluginZip="org.waywallen.open-wallpaper-engine-${version}-linux-x86_64.zip"
              (
                cd "$out"
                zip -qr "$out/share/waywallen/plugins/$pluginZip" \
                  files.txt \
                  plugin.toml \
                  main.lua \
                  probe.lua \
                  i18n \
                  wallpaper_engine \
                  lib \
                  bin
              )
              ln -s "share/waywallen/plugins/$pluginZip" "$out/$pluginZip"
            }

            postFixupHooks+=(bundleWaywallenPlugin)
          '';

          meta = {
            description = "Wallpaper Engine plugin bundle for Waywallen";
            homepage = "https://github.com/waywallen/open-wallpaper-engine";
            license = lib.licenses.gpl3Only;
            platforms = ["x86_64-linux"];
          };
        }
    ) {};
in {
  config = {
    perSystem = {pkgs, ...}: {
      packages.waywallen = package pkgs;
      packages.waywallen-open-wallpaper-engine-plugin = openWallpaperEnginePlugin pkgs;
    };
  };
}
