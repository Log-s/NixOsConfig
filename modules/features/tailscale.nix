{ self, ... }: {
  flake.nixosModules.tailscale = { ... }: {
    services.tailscale = {
      enable = true;
      # "client" sets the reverse-path filter to loose so exit nodes and
      # subnet routes advertised by other nodes work.
      useRoutingFeatures = "client";
      # Let log_s run `tailscale up/down/set` without sudo.
      extraSetFlags = [ "--operator=log_s" ];
    };
  };
}
