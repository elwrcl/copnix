{ ... }:
{
  # Discord Phoenix
  #   app-X.Y.Z/     Canary hosts (app-0.0.0 is the seed below)
  #   phoenix-X.Y.Z/ Phoenix builds the updater installs
  #   userdata/      shared profile
  flake.homeModules.home-discord-phoenix =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.elars.discordPhoenix;

      distro = pkgs.fetchurl {
        url = "https://canary.dl2.discordapp.net/distro/app/canary/linux/x64/1.0.2573/full.distro";
        hash = "sha256-1SIViOF1zWySKCYGEIAok2y2DGpEW2eKv1O8vBg+V+U=";
      };

      icon = pkgs.runCommand "discord-phoenix-icon" { } ''
        ${pkgs.brotli}/bin/brotli -d < ${distro} \
          | ${pkgs.gnutar}/bin/tar xf - --wildcards --strip-components=1 '*/discord.png'
        install -Dm644 discord.png $out/share/icons/hicolor/256x256/apps/discord-phoenix.png
      '';

      conformanceShim = pkgs.stdenv.mkDerivation {
        pname = "vk-conformance-shim";
        version = "1";
        dontUnpack = true;
        buildInputs = [ pkgs.vulkan-headers ];
        buildPhase = ''
          $CC -shared -fPIC -O2 -fvisibility=hidden \
            -o libconformance_shim.so ${./conformance_shim.c}
        '';
        installPhase = ''
          install -Dm755 libconformance_shim.so $out/lib/libconformance_shim.so
          mkdir -p $out/share/vulkan/explicit_layer.d
          cat > $out/share/vulkan/explicit_layer.d/VK_LAYER_TEST_conformance_shim.json <<JSON
          {"file_format_version":"1.0.0","layer":{"name":"VK_LAYER_TEST_conformance_shim","type":"GLOBAL",
           "library_path":"$out/lib/libconformance_shim.so","api_version":"1.3.0","implementation_version":"1",
           "description":"Report conformanceVersion 1.3 for hasvk",
           "functions":{"vkGetInstanceProcAddr":"shim_GetInstanceProcAddr","vkGetDeviceProcAddr":"shim_GetDeviceProcAddr"}}}
          JSON
        '';
      };

      # i965 with its encode entrypoints hidden: Phoenix ranks vulkan-vaapi
      # (~20 ms/frame on IVB) above vulkan-video (hasvk, ~1 ms), and hiding all
      # of VA-API would also take away H.264 decode (streams and inline video).
      vaDecodeOnly = pkgs.stdenv.mkDerivation {
        pname = "va-decode-only";
        version = "1";
        dontUnpack = true;
        buildInputs = [ pkgs.libva ];
        buildPhase = ''
          $CC -shared -fPIC -O2 -fvisibility=hidden \
            -o i965dec_drv_video.so ${./va_decode_only.c} -ldl
        '';
        installPhase = ''
          install -Dm755 i965dec_drv_video.so $out/lib/dri/i965dec_drv_video.so
        '';
      };

      launch = pkgs.writeShellScript "discord-phoenix-launch" ''
        set -eu
        ROOT="$HOME/.local/share/discordcanary-phoenix"
        if [ ! -x "$ROOT/app-0.0.0/DiscordCanary" ]; then
          mkdir -p "$ROOT/app-0.0.0"
          ${pkgs.brotli}/bin/brotli -d < ${distro} \
            | ${pkgs.gnutar}/bin/tar xf - --strip-components=1 -C "$ROOT/app-0.0.0"
          chmod -R u+w "$ROOT/app-0.0.0"
        fi
        export DISCORD_USER_DATA_DIR="$ROOT/userdata"
        mkdir -p "$DISCORD_USER_DATA_DIR"
        export LD_LIBRARY_PATH="/run/opengl-driver/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        export VK_ADD_DRIVER_FILES=/run/opengl-driver/share/vulkan/icd.d
        # NixOS's /etc/zoneinfo points into /etc/static, which the FHS sandbox
        # lacks, so /etc/localtime dangles and Phoenix shows UTC.
        if [ -z "''${TZ:-}" ]; then
          tz=$(readlink /.host-etc/localtime 2>/dev/null || true)
          case "$tz" in */zoneinfo/*) export TZ="''${tz#*/zoneinfo/}" ;; esac
        fi
        export TZDIR=${pkgs.tzdata}/share/zoneinfo

        PHX=$(ls -d "$ROOT"/phoenix-* 2>/dev/null | sort -V | tail -1)
        if [ "''${1:-}" = "--host" ] || [ -z "$PHX" ]; then
          [ "''${1:-}" = "--host" ] && shift
          APP=$(ls -d "$ROOT"/app-* | sort -V | tail -1)
          export LD_LIBRARY_PATH="$APP:$LD_LIBRARY_PATH"
          exec "$APP/DiscordCanary" \
            ''${WAYLAND_DISPLAY:+--ozone-platform=wayland --enable-features=WaylandWindowDecorations --enable-wayland-ime=true} "$@"
        fi

        if [ -n "''${PHOENIX_GL:-}" ]; then
          # Hide every Vulkan driver so wgpu falls back to its GLES backend.
          export VK_LOADER_DRIVERS_SELECT=none-on-purpose
        else
          export VK_ADD_LAYER_PATH="${conformanceShim}/share/vulkan/explicit_layer.d"
          export VK_INSTANCE_LAYERS=VK_LAYER_TEST_conformance_shim
        fi
        export ZED_DEVICE_ID=0166 # gpui's GPU blocklist does not know about IVB
        # Default: VA-API decode only; PHOENIX_VAAPI=1 gives the full i965
        # driver (VA-API encode too), PHOENIX_VAAPI=none hides VA-API entirely.
        case "''${PHOENIX_VAAPI:-}" in
          "") export LIBVA_DRIVER_NAME=i965dec LIBVA_DRIVERS_PATH=${vaDecodeOnly}/lib/dri ;;
          none) export LIBVA_DRIVER_NAME=none LIBVA_DRIVERS_PATH=/nonexistent ;;
        esac
        ${lib.concatStrings (lib.mapAttrsToList (k: v: "export ${k}=\"${v}\"\n") cfg.env)}
        exec "$PHX/DiscordCanary" "$@"
      '';

      discord-phoenix = pkgs.buildFHSEnv {
        name = "discord-phoenix";
        targetPkgs =
          p:
          (p.discord-canary.unwrappedDiscord.passthru.targetPkgs p)
          ++ (with p; [
            vulkan-loader
            libva
            pipewire
            wayland
            libglvnd
            openssl
            zlib
            sqlite
            gst_all_1.gstreamer
            gst_all_1.gst-plugins-base
            gst_all_1.gst-plugins-good
            gst_all_1.gst-plugins-bad
            gst_all_1.gst-libav
          ]);
        runScript = launch;
      };
    in
    {
      options.elars.discordPhoenix.env = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = { };
        description = ''
          Variables exported for Phoenix only (not the Canary host), inside
          double quotes, so `$ROOT` (the install root) and `$HOME` expand.
        '';
      };

      config.home.packages = [
        discord-phoenix
        icon
      ];

      config.xdg.desktopEntries.discord-phoenix = {
        name = "Discord Phoenix";
        genericName = "All-in-one cross-platform voice and text chat";
        exec = "discord-phoenix %U";
        icon = "discord-phoenix";
        categories = [
          "Network"
          "InstantMessaging"
        ];
      };
    };
}
