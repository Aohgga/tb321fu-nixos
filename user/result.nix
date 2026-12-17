# Personal entry for channel users (no flake).  Use <nixpkgs> and optionally
# <nixpkgs-unstable>; if only one channel is available, both arguments can
# point at the same package set.
{ nixpkgs ? <nixpkgs>
, nixpkgsUnstable ? <nixpkgs>
}:
let
  unstablePkgs = import nixpkgsUnstable { system = "aarch64-linux"; };
  dshSrc = builtins.fetchGit {
    url = "https://github.com/moraxyc/deepseek-harness.nix.git";
    rev = "d864658ffcbc2515dcb13e94bee0977ad198b8ba";
  };
  nixkitsSrc = builtins.fetchGit {
    url = "https://github.com/Kihara777/NixKits.git";
    rev = "b9686774f6a5fa88e1efaf04d24ec7b194b4eaa9";
  };
  dsh = import ./pkgs/dsh.nix {
    pkgs = unstablePkgs;
    inherit dshSrc nixkitsSrc;
  };
in
import ../default.nix {
  inherit nixpkgs nixpkgsUnstable;
  extraModules = [ ./profile.nix ];
  extraSpecialArgs = { inherit unstablePkgs dsh; };
}
