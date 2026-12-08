{
  description = "Carmine for Scarlet";

  nixConfig = {
    extra-substituters = [ "https://scarlet-rust-toolchain.cachix.org" ];
    extra-trusted-public-keys = [
      "scarlet-rust-toolchain.cachix.org-1:p+coBExi0nNTIvWF/oM9H9/1/GhwFtqGZ2Vs+4pYl6o="
    ];
  };

  inputs = {
    # The Scarlet toolchain and its Cargo builder.
    scarlet-rust-nix.url = "github:petitstrawberry/scarlet-rust-nix/4fc8f51c28700bcdf99d3e6a9df8efe7345ccef7";
    # The toolchain's own package set, so its cached builds are reused.
    nixpkgs.follows = "scarlet-rust-nix/nixpkgs";
  };

  outputs =
    { nixpkgs, scarlet-rust-nix, ... }:
    let
      lib = nixpkgs.lib;
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
    in
    {
      # Scarlet artifacts, for Scarlet images to compose:
      #
      #   scarlet-aarch64  bin/carmine
      #   scarlet-riscv64  bin/carmine
      packages = lib.genAttrs systems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          src = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.unions [
              ./.cargo
              ./Cargo.toml
              ./Cargo.lock
              ./LICENSE
              ./carmine-core
              ./carmine
            ];
          };
          scarlet =
            arch: target:
            scarlet-rust-nix.lib.buildRustPackage {
              inherit pkgs src target;
              name = "carmine-scarlet-${arch}";
              cargoHash = "sha256-bBotVkV5vL4m4y33QL2ZC1F2HMcbZLRjSD5p+E+Lyqo=";
              # The ring fork generates its C headers only in a Git checkout,
              # which a vendored Git source no longer is.
              vendorFixup = ''
                for ring in $vendor/source-git-*/ring-*; do touch "$ring/.git"; done
              '';
              package = "carmine";
              bins = [ "carmine" ];
              postInstall = ''
                install -Dm644 ${src}/LICENSE $out/share/licenses/carmine/LICENSE
              '';
            };
        in
        {
          scarlet-aarch64 = scarlet "aarch64" "aarch64-unknown-scarlet";
          scarlet-riscv64 = scarlet "riscv64" "riscv64gc-unknown-scarlet";
        }
      );
    };
}
