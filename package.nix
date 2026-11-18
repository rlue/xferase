# gemset.nix is generated from Gemfile.lock;
# regenerate it with `bundix` whenever the lockfile changes
# (delete it first if a gem changed groups: bundix reuses existing entries).
{ lib, stdenvNoCC, runCommand, bundlerEnv, ruby, makeWrapper
, exiftool, ffmpeg-headless, imagemagick, mediainfo, optipng, tzdata
}:

let
  # Bundler evaluates the gemspec at runtime, where there is no git repo for
  # its `git ls-files`; it only needs the dependencies from it, so this copy
  # lists files with a glob instead. (The published gem is unaffected.)
  gemspec = runCommand "xferase-gemspec" { } ''
    mkdir $out
    substitute ${./xferase.gemspec} $out/xferase.gemspec \
      --replace-fail '`git ls-files bin lib README.md`.split' \
                     "Dir['bin/*', 'lib/**/*.rb', 'README.md']"
  '';

  # Includes xferase itself, as a path gem (the Gemfile is just `gemspec`).
  # bundlerEnv makes no binstubs for path gems, hence the wrapper below
  # rather than bundlerApp.
  gems = bundlerEnv {
    name = "xferase-gems";
    inherit ruby;
    gemdir = ./.;
    groups = [ "default" ];
    # Copied beside the Gemfile, where `gemspec` (and the path gem) look.
    # As strings within the source, so they keep their names in the store.
    extraConfigPaths = [ "${gemspec}/xferase.gemspec" ] ++ map (p: "${./.}/${p}") [ "lib" "bin" ];
  };
in
stdenvNoCC.mkDerivation {
  pname = "xferase";
  version = gems.gems.xferase.version;

  src = lib.fileset.toSource {
    root = ./.;
    fileset = ./bin;
  };

  nativeBuildInputs = [ makeWrapper ];

  # bin/xferase only `require`s; bundler/setup is what puts the env's gems
  # (and xferase's own lib/) on the load path.
  # PATH: what photein shells out to (the Dockerfile's apk packages).
  # ImageMagick reads HEIC through libheif; ffmpeg-headless includes ffprobe.
  # TZDIR: without it, TZ=Region/City doesn't resolve, and photein names
  # videos in whatever zone ActiveSupport picks for offset 0 (Casablanca).
  installPhase = ''
    runHook preInstall
    install -Dm755 bin/xferase $out/share/xferase/xferase
    makeWrapper ${gems.wrappedRuby}/bin/ruby $out/bin/xferase \
      --set BUNDLE_WITHOUT development \
      --set-default TZDIR ${tzdata}/share/zoneinfo \
      --add-flags "-rbundler/setup $out/share/xferase/xferase" \
      --prefix PATH : ${lib.makeBinPath [ exiftool ffmpeg-headless imagemagick mediainfo optipng ]}
    runHook postInstall
  '';

  passthru = { inherit gems; };

  meta = {
    description = "Import/rename photos & videos from one directory to another";
    homepage = "https://github.com/rlue/xferase";
    license = lib.licenses.mit;
    mainProgram = "xferase";
    platforms = lib.platforms.linux; # rb-inotify
  };
}
