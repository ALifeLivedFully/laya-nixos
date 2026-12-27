
# Laya NixOS service

CPU-first Nix flake packaging for [Laya](https://github.com/NandhaKishorM/laya) 0.6.0 and its HTTP decision server.

The package uses nixpkgs' Python and CPU PyTorch packages rather than the upstream CUDA-only `torch-bin` package.

## Add as a flake input

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    laya = {
      url = "github:ALifeLivedFully/laya-nixos";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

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

Then enable the service in `configuration.nix`:

```nix
services.laya.enable = true;
```

Defaults:

- Listen address: `127.0.0.1`
- Port: `8000`
- Device: `cpu`
- CPU threads: `4`
- Model preloading: enabled
- Models: `english`, `multilingual`, `typed-decisions`
- Firewall: unchanged

Apply the configuration:

```bash
sudo nixos-rebuild switch --flake .#my-host
systemctl status laya
curl http://127.0.0.1:8000/health
```

## Configuration

```nix
services.laya = {
  enable = true;

  host = "127.0.0.1";
  port = 8000;

  device = "cpu";
  threads = 4;

  preload = true;
  models = [
    "english"
    "multilingual"
    "typed-decisions"
  ];

  openFirewall = false;

  # Optional:
  # apiKeyFile = "/run/secrets/laya-api-key";
};
```

| Option | Default | Description |
|---|---|---|
| `enable` | `false` | Enable the service |
| `package` | packaged Laya | Override the server package |
| `host` | `127.0.0.1` | Listening address |
| `port` | `8000` | HTTP port |
| `device` | `cpu` | PyTorch device |
| `threads` | `4` | CPU thread limit; `null` uses PyTorch defaults |
| `preload` | `true` | Load models at startup |
| `models` | Three standard models | Checkpoints to load |
| `openFirewall` | `false` | Open the configured TCP port |
| `stateDirectory` | `laya` | Persistent model-cache directory |
| `apiKeyFile` | `null` | Optional bearer-token file |

## Authentication

Laya supports bearer authentication through `LAYA_API_KEY`.

Create a secret file outside the Nix store and configure:

```nix
services.laya.apiKeyFile = "/run/secrets/laya-api-key";
```

The module supplies the file to systemd using `LoadCredential`. The service reads the credential and exports `LAYA_API_KEY` at startup.

When authentication is enabled:

- Every route requires `Authorization: Bearer <key>`.
- Interactive API documentation and the OpenAPI schema are disabled.
- The health endpoint remains available with a restricted response.

The API key does not encrypt traffic. Use HTTPS through a trusted reverse proxy when accessing the service remotely. Only expose the listening address and firewall port when you intend to permit network access.

## Running without the NixOS module

Build and run the packaged server:

```bash
nix build .#laya-serve
./result/bin/laya-serve
```

Or:

```bash
nix run .#laya-serve
```

## Development shell

The flake retains the original uv-based development workflow:

```bash
nix develop
```

It uses Python 3.12 and installs the PyPI Laya 0.6.0 package with CPU PyTorch.

## Testing and status

The following have been tested:

- Building the Nix package on x86_64-linux.
- Running the packaged HTTP server.
- Loading the standard checkpoints and performing inference.
- Building the NixOS module as a system configuration.
- Running the service inside a NixOS VM.
- Accessing the VM service through forwarded host ports.
- Performing actual inference through the VM-hosted service.
- Importing the flake from a separate consumer configuration using a local Git source.

The NixOS VM test successfully loaded all three standard checkpoints using a 10 GiB virtual disk and 6 GiB of RAM. These are test-environment settings, not established minimum production requirements.

### Limitations

- CPU support is the tested configuration.
- CUDA/GPU support has not been implemented or verified.
- The package currently targets nixpkgs' Python 3.13 environment.
- Only x86_64-linux has been verified.
- The first model load requires network access to download checkpoints. Subsequent starts use the persistent state directory.

This is an initial community packaging effort, not an upstream-supported NixOS package.

