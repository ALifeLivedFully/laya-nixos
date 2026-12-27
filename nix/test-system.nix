{ ... }: {
  imports = [ ./module.nix ];

  # boot.isContainer = true;

  fileSystems."/" = {
    device = "none";
    fsType = "tmpfs";
  };

  networking.hostName = "laya-test";

  services.laya.enable = true;

  users.users.root.initialPassword = "laya-test";
  services.getty.autologinUser = "root";

  virtualisation.diskSize = 10 * 1024;
  # virtualisation.vmVariant.virtualisation.memorySize = 6144;
  # services.laya.host = "0.0.0.0";

  virtualisation.vmVariant = {
  virtualisation = {
    memorySize = 6144;

    forwardPorts = [
      {
        from = "host";
        host.address = "127.0.0.1";
        host.port = 18000;
        guest.port = 8000;
      }
    ];
  };

  services.laya.host = "0.0.0.0";
  networking.firewall.allowedTCPPorts = [ 8000 ];
};


  system.stateVersion = "25.11";
}
