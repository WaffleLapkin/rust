{
  pkgs ? import <nixpkgs> { },
  fenix ? import (fetchTarball "https://github.com/nix-community/fenix/archive/main.tar.gz") { },
}:
let
  fromManifestFile = file: (fenix.fromManifest (builtins.fromTOML (builtins.readFile file)));

  stage0-file = ../../../src/stage0;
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
in pkgs.mkShell {
    buildInputs = [
        (fenix.combine [
            (compiler.withComponents ["rustc" "cargo" "rust-std" "rust-src" "rust-analyzer" ])
            rustfmt.rustfmt
        ])
    ];
}
