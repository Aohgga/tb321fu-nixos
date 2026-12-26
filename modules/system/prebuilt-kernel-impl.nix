{ lib, ... }:
let
  # Copy the cache into the Nix store so it works regardless of where the
  # repository was cloned.
  kernelCache = builtins.path {
    path = ../../prebuilt/kernel;
    name = "tb321fu-kernel-cache";
  };
in
{
  nix.settings = {
    substituters = lib.mkAfter [
      "file://${kernelCache}"
    ];
    trusted-public-keys = lib.mkAfter [
      "tb321fu-kernel-1:CZb1JoMfqIpRMoqwPcNi3vnMuiW2c5oBwWJ3vmNaXq4="
    ];
  };
}
