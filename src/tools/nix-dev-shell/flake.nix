{
  description = "rustc dev shell";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  inputs.fenix = {
    url = "github:nix-community/fenix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      fenix,
    }:
    let
      inherit (nixpkgs) lib;
      forEachSystem = lib.genAttrs lib.systems.flakeExposed;
    in
    {
      devShells = forEachSystem (system: {
        default = nixpkgs.legacyPackages.${system}.callPackage ./shell.nix { fenix = fenix.packages.${system}; };
      });

      packages = forEachSystem (system: {
        default = nixpkgs.legacyPackages.${system}.callPackage ./x { };
      });
    };
}
