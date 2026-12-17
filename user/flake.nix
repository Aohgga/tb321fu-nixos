{
  description = "Personal TB321FU configuration";

  inputs = {
    base = {
      url = "path:..";
      flake = false;
    };
    nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.xz";
    nixpkgs-unstable.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.xz";
    deepseek-harness = {
      url = "github:moraxyc/deepseek-harness.nix/d864658ffcbc2515dcb13e94bee0977ad198b8ba";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    nixkits = {
      url = "github:Kihara777/NixKits/b9686774f6a5fa88e1efaf04d24ec7b194b4eaa9";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs =
    { self, base, nixpkgs, nixpkgs-unstable, deepseek-harness, nixkits }:
    let
      unstablePkgs = nixpkgs-unstable.legacyPackages.aarch64-linux;
      dsh = import ./pkgs/dsh.nix {
        pkgs = unstablePkgs;
        dshSrc = deepseek-harness;
        nixkitsSrc = nixkits;
      };
      result = import "${base}/default.nix" {
        nixpkgs = nixpkgs;
        nixpkgsUnstable = nixpkgs-unstable;
        extraModules = [ ./profile.nix ];
        extraSpecialArgs = { inherit unstablePkgs dsh; };
      };
    in
    {
      nixosConfigurations.tb321fu = result.system;
      images.tb321fu = {
        inherit (result.images) rootfs super boot;
      };
    };
}
