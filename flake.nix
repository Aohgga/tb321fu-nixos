{
  description = "Lenovo Legion Y700 2025 (TB321FU) NixOS device modules";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.xz";
  };

  outputs =
    { nixpkgs, ... }:
    let
      buildPkgs = nixpkgs.legacyPackages.x86_64-linux;
      crossPkgs = buildPkgs.pkgsCross.aarch64-multiplatform;
      tbKernel = import ./pkgs/kernel { pkgs = crossPkgs; };
      tbDeviceModule = { ... }: {
        imports = [ ./base.nix ];
        _module.args = { inherit tbKernel; };
      };
    in
    {
      nixosModules.default = tbDeviceModule;
      nixosModules.tb321fu = tbDeviceModule;
    };
}
