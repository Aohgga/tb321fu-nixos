{ lib, ... }:
{
  # Kernel only.  The cache is inside the repository so a clone does not need
  # to rebuild the kernel just to use the tablet configuration.
  nix.settings = {
    substituters = lib.mkAfter [
      "file:///etc/nixos/prebuilt/kernel"
    ];
    trusted-public-keys = lib.mkAfter [
      "tb321fu-kernel-1:6kjLf6BQTIAcmp/R89N7WskUxwWD8QnNedZtjIxazqM="
    ];
  };
}
