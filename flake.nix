{
  description = "Laya CPU-first package and NixOS service";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;

      overlay = final: prev:
        let
          layaPackages = final.callPackage ./nix/package.nix { };
        in {
          laya = layaPackages.laya;
          laya-serve = layaPackages.laya-serve;
        };
    in {
      overlays.default = overlay;

      nixosConfigurations.laya-test =
      nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [ ./nix/test-system.nix ];
      };

      nixosModules.default = import ./nix/module.nix;
      nixosModules.laya = import ./nix/module.nix;

      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ overlay ];
          };
        in {
          default = pkgs.laya-serve;
          laya = pkgs.laya;
          laya-serve = pkgs.laya-serve;
        });

      # Keep the existing uv-based development workflow.
      devShells = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
        in {
          default = pkgs.mkShell {
            packages = with pkgs; [
              python312
              uv
              stdenv.cc.cc.lib
            ];

            shellHook = ''
              export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath [
                pkgs.stdenv.cc.cc.lib
              ]}:$LD_LIBRARY_PATH"

              if [ ! -f pyproject.toml ]; then
                cat > pyproject.toml <<'EOF'
[project]
name = "laya-test"
version = "0.1.0"
requires-python = ">=3.12"
dependencies = [
    "laya==0.6.0",
    "torch",
]

[tool.uv.sources]
torch = { index = "pytorch-cpu" }

[[tool.uv.index]]
name = "pytorch-cpu"
url = "https://download.pytorch.org/whl/cpu"
explicit = true
EOF
              fi

              if [ ! -f uv.lock ]; then
                uv lock
              fi

              uv sync --locked --extra-index-url https://download.pytorch.org/whl/cpu
              source .venv/bin/activate
            '';
          };
        });
    };
}
