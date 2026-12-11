{pkgs}: let
  beam = pkgs.beam-overlay;
  pinned = beam.mkToolchain {
    elixir.version = "1.19.7";
    erlang-otp.version = "28";
    extraPackages = [pkgs.hello];
  };
  elixir120WithOtp29 = beam.mkToolchain {
    elixir.version = "1.20.5";
    erlang-otp.version = "29";
  };
  erlangOnly = beam.mkToolchain {
    elixir.enable = false;
    erlang-otp.version = "28";
  };
  withArchives = beam.mkToolchain {
    elixir.version = "1.19.7";
    erlang-otp.version = "28";
    tools.phx_new.enable = true;
    tools.igniter_new.enable = true;
  };
  oldElixirWithPhoenix = beam.mkToolchain {
    elixir.version = "1.16.3";
    erlang-otp.version = "26";
    tools.phx_new.enable = true;
  };
  unknownPhoenixArchive = beam.mkToolchain {
    elixir.version = "1.19.7";
    erlang-otp.version = "28";
    tools.phx_new = {
      enable = true;
      version = "9.9.9";
    };
  };
  withNativeTools = beam.mkToolchain {
    elixir.version = "1.19.7";
    erlang-otp.version = "28";
    tools = {
      livebook.enable = true;
      tailwindcss = {
        enable = true;
        major = 3;
      };
      esbuild.enable = true;
    };
  };
  withTailwind4 = beam.mkToolchain {
    elixir.version = "1.19.7";
    erlang-otp.version = "28";
    tools.tailwindcss = {
      enable = true;
      major = 4;
    };
  };
  manifestVersions = dir:
    map (pkgs.lib.removeSuffix ".json") (
      pkgs.lib.attrNames (
        pkgs.lib.filterAttrs
        (name: type: type == "regular" && pkgs.lib.hasSuffix ".json" name)
        (builtins.readDir dir)
      )
    );
  latestMatching = prefix: versions: let
    matching =
      if prefix == null
      then versions
      else
        builtins.filter (version:
          version == prefix || pkgs.lib.hasPrefix "${prefix}." version)
        versions;
  in
    pkgs.lib.last (pkgs.lib.sort pkgs.lib.versionOlder matching);
  otpVersions = manifestVersions ../manifests/erlang-otp;
  phxNewVersions = manifestVersions ../manifests/archives/phx_new;
  igniterNewVersions = manifestVersions ../manifests/archives/igniter_new;
in {
  elixirBinApiRemoved = !(pkgs ? elixir-bin);
  legacyElixirUsesOverlayOtp =
    beam.elixir."1.15.8".erlang.drvPath
    == beam."erlang-otp"."26".drvPath;
  otpLatestAlias = beam."erlang-otp".latest.version == latestMatching null otpVersions;
  otpMajorAlias = beam."erlang-otp"."28".version == latestMatching "28" otpVersions;
  otpMinorAlias = beam."erlang-otp"."28.5".version == latestMatching "28.5" otpVersions;
  otp25Unavailable =
    !(builtins.tryEval (builtins.deepSeq (beam.mkToolchain {
        elixir.enable = false;
        erlang-otp.version = "25";
      })
      true)).success;
  phoenixArchive = withArchives.beamScope.archives.phx_new.version == latestMatching null phxNewVersions;
  igniterArchive = withArchives.beamScope.archives.igniter_new.version == latestMatching null igniterNewVersions;
  phoenixArchiveRequiresCompatibleElixir =
    !(builtins.tryEval (builtins.deepSeq oldElixirWithPhoenix true)).success;
  unknownPhoenixArchiveRejected =
    !(builtins.tryEval (builtins.deepSeq unknownPhoenixArchive true)).success;
  livebookSelected = withNativeTools.beamScope.tools.livebook.version == pkgs.livebook.version;
  tailwind3Selected = withNativeTools.beamScope.tools.tailwindcss.version == pkgs.tailwindcss_3.version;
  tailwind4Selected = withTailwind4.beamScope.tools.tailwindcss.version == pkgs.tailwindcss_4.version;
  esbuildSelected = withNativeTools.beamScope.tools.esbuild.version == pkgs.esbuild.version;
  pinnedElixir = pinned.beamScope.elixir.version == "1.19.7";
  explicitOtpUsedForElixir =
    pinned.beamScope.elixir.otpVersion == pinned.beamScope.erlang.version;
  elixir120SupportsOtp29 =
    elixir120WithOtp29.beamScope.elixir.version
    == "1.20.5"
    && builtins.head (pkgs.lib.splitString "." elixir120WithOtp29.beamScope.erlang.version) == "29"
    && elixir120WithOtp29.beamScope.elixir.otpVersion == elixir120WithOtp29.beamScope.erlang.version;
  defaultElixir120UsesOtp29 =
    builtins.head (pkgs.lib.splitString "." beam.elixir."1.20.5".otpVersion) == "29";
  defaultElixir119UsesOtp28 =
    builtins.head (pkgs.lib.splitString "." beam.elixir."1.19.7".otpVersion) == "28";
  erlangOnlyHasNoElixir = pinned.beamScope.elixir != null && erlangOnly.beamScope.elixir == null;
  erlangOnlySelectsRequestedOtp =
    builtins.head (pkgs.lib.splitString "." erlangOnly.beamScope.erlang.version) == "28";
  packagesAreDerivations = pinned ? outPath && erlangOnly ? outPath;
}
