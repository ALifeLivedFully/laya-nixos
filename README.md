# Laya NixOS service

CPU-first Nix flake packaging for Laya 0.6.0 and its Jev-compatible HTTP
server. The package uses nixpkgs' Python and PyTorch packages; it does not
use the upstream CUDA-only `torch-bin` package.

## Add as a flake input

```nix
{
  inputs.laya.url = "github:YOUR-ACCOUNT/laya-nixos";

  outputs = { self, nixpkgs, laya, ... }: {
    nixosConfigurations.my-host = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        laya.nixosModules.default
        ./configuration.nix
      ];
    };
  };
}
```

Then in `configuration.nix`:

```nix
services.laya = {
  enable = true;
  # Defaults: localhost:8000, CPU, 4 threads.
};
```

Apply with:

```bash
sudo nixos-rebuild switch --flake .#my-host
systemctl status laya
curl http://127.0.0.1:8000/health
```

## Options

- `services.laya.package`: override the server package.
- `services.laya.host`: bind address, default `127.0.0.1`.
- `services.laya.port`: default `8000`.
- `services.laya.device`: default `cpu`.
- `services.laya.threads`: default `4`; set `null` for PyTorch's default.
- `services.laya.preload`: default `true`.
- `services.laya.models`: default all three standard checkpoints.
- `services.laya.openFirewall`: default `false`.
- `services.laya.stateDirectory`: persistent model cache directory name.
- `services.laya.apiKeyFile`: optional bearer-token file.

To expose it beyond localhost, set `host` to an appropriate interface address.
Only set `openFirewall = true` when you intend to accept network connections.
Use an API key and a trusted network or reverse proxy for remote access.

## Build and run without NixOS

```bash
nix run .#laya-serve
```

## Important status

The flake also retains the uv-based development shell used during initial
local testing. This is an initial CPU-oriented implementation. It has not yet been built or
evaluated on NixOS. PyTorch and Transformers packaging changes between nixpkgs
revisions can require adjustments. Test the flake before relying on it in a
system configuration.
