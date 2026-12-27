{ config, lib, pkgs, ... }:

let
  cfg = config.services.laya;
  packageSet = pkgs.callPackage ./package.nix { };

  start = pkgs.writeShellScript "laya-serve-start" ''
    set -eu
    ${lib.optionalString (cfg.apiKeyFile != null) ''
      export LAYA_API_KEY="$(cat "$CREDENTIALS_DIRECTORY/apikey")"
    ''}
    exec ${cfg.package}/bin/laya-serve
  '';
in
{
  options.services.laya = {
    enable = lib.mkEnableOption "the Laya HTTP decision server";

    package = lib.mkOption {
      type = lib.types.package;
      default = packageSet.laya-serve;
      defaultText = lib.literalExpression
        "(pkgs.callPackage ./nix/package.nix { }).laya-serve";
      description = "Package providing the laya-serve executable.";
    };

    host = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Address on which the HTTP server listens.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8000;
      description = "HTTP server port.";
    };

    device = lib.mkOption {
      type = lib.types.str;
      default = "cpu";
      description = ''
        PyTorch device passed through as LAYA_DEVICE. The default package is
        built with nixpkgs' CPU PyTorch; GPU users must override the package
        with a CUDA-enabled environment and set the matching device here.
      '';
    };

    threads = lib.mkOption {
      type = lib.types.nullOr lib.types.int;
      default = 4;
      description = "Maximum PyTorch CPU threads; null leaves the PyTorch default.";
    };

    preload = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Load model checkpoints when the service starts.";
    };

    models = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "english" "multilingual" "typed-decisions" ];
      description = "Checkpoint names to preload.";
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to open the configured TCP port.";
    };

    stateDirectory = lib.mkOption {
      type = lib.types.str;
      default = "laya";
      description = "Persistent directory name used for downloaded model files.";
    };

    apiKeyFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        Optional file containing a bearer token. The token is supplied to
        systemd through LoadCredential and is not embedded in the Nix store.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.laya = {
      description = "Laya HTTP decision server";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];

      environment = {
        LAYA_HOST = cfg.host;
        LAYA_PORT = toString cfg.port;
        LAYA_DEVICE = cfg.device;
        LAYA_PRELOAD = if cfg.preload then "1" else "0";
        LAYA_MODELS = lib.concatStringsSep "," cfg.models;
        HF_HOME = "/var/lib/${cfg.stateDirectory}";
      } // lib.optionalAttrs (cfg.threads != null) {
        LAYA_THREADS = toString cfg.threads;
      };

      serviceConfig = {
        Type = "simple";
        ExecStart = start;
        Restart = "on-failure";
        RestartSec = 5;
        TimeoutStartSec = 600;

        DynamicUser = true;
        StateDirectory = cfg.stateDirectory;
        StateDirectoryMode = "0750";
        UMask = "0077";

        NoNewPrivileges = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        PrivateDevices = cfg.device == "cpu";
        ProtectControlGroups = true;
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        RestrictSUIDSGID = true;
        LockPersonality = true;
        RestrictNamespaces = true;
        RestrictAddressFamilies = [ "AF_UNIX" "AF_INET" "AF_INET6" ];
      } // lib.optionalAttrs (cfg.apiKeyFile != null) {
        LoadCredential = [ "apikey:${cfg.apiKeyFile}" ];
      };
    };

    networking.firewall.allowedTCPPorts =
      lib.optional cfg.openFirewall cfg.port;
  };
}
