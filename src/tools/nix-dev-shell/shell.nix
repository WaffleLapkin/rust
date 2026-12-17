{
  pkgs ? import <nixpkgs> { },
  fenix ? import (fetchTarball "https://github.com/nix-community/fenix/archive/main.tar.gz") { },
}:
let
  inherit (pkgs.lib) lists attrsets makeLibraryPath;

  x = pkgs.callPackage ./x { };
  inherit (x.passthru) cacert env;

  fromManifestFile = file: (fenix.fromManifest (builtins.fromTOML (builtins.readFile file)));

  stage0-file = ../../stage0;
  stage0 = builtins.listToAttrs (
    builtins.map
      (l: { name = builtins.elemAt l 0; value = builtins.elemAt l 1; })
      (builtins.filter builtins.isList (builtins.split "([^#\n][^=\n]*)=([^\n]*)\n" (builtins.readFile stage0-file)))
    );

  fetchManifest = dist-server: date: channel: hash: pkgs.fetchurl { url = "${dist-server}/dist/${date}/channel-rust-${channel}.toml"; sha256 = hash; };
  stage0-compiler-manifest = fetchManifest stage0.dist_server stage0.compiler_date stage0.compiler_version stage0.compiler_channel_manifest_hash;
  stage0-rustfmt-manifest = fetchManifest stage0.dist_server stage0.rustfmt_date stage0.rustfmt_version stage0.rustfmt_channel_manifest_hash;

  compiler = (fromManifestFile stage0-compiler-manifest);
  rustfmt = (fromManifestFile stage0-rustfmt-manifest);
in
pkgs.mkShell {
  name = "rustc-shell";

  inputsFrom = [ x ];
  packages = [
    pkgs.git
    pkgs.nix
    pkgs.glibc.out
    pkgs.glibc.static
    (fenix.combine [
      (compiler.withComponents ["rustc" "cargo" "rust-std" "rust-src" "rust-analyzer" ])
      rustfmt.rustfmt
    ])
    x
    # Get the runtime deps of the x wrapper
  ] ++ lists.flatten (attrsets.attrValues env);

  env = {
    # Avoid creating text files for ICEs.
    RUSTC_ICE = 0;
    SSL_CERT_FILE = cacert;
    # cargo seems to dlopen libcurl, so we need it in the ld library path
    LD_LIBRARY_PATH = "${makeLibraryPath [pkgs.stdenv.cc.cc.lib pkgs.curl pkgs.zlib]}";
  };

  # Without this, the c compiler runs with `-O2` by default. This causes
  # problems with miri native-lib tests (rust-lang/miri#5393).
  hardeningDisable = [ "fortify" ];
}
