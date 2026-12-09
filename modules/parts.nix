{
  config = {
    # The only host is x86_64; other systems would just be perSystem
    # packages (niri, noctalia) that can't build there.
    systems = [ "x86_64-linux" ];
  };
}
