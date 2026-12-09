{ self, inputs, ... }: {
  flake.nixosModules.hosts = { ... }: {
    # localhost and 127.0.0.2 <hostname> are already written by NixOS;
    # only the extra alias needs declaring.
    networking.hosts."127.0.0.1" = [ "l0calh0st" ];
  };
}
