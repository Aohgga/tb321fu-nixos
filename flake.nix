{
  description = "Lenovo Legion Y700 2025 (TB321FU) NixOS configuration";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.xz";
    nixpkgs-unstable.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.xz";
    nix-flatpak.url = "github:gmodena/nix-flatpak/02656785ab214fa1c9655f1beaaf0269eeeec2ca";
    qtengine = {
      url = "github:kossLAN/qtengine/6b54ba521e96867fdf6af291d7cf5aaa2082c251";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, nixpkgs-unstable, nix-flatpak, qtengine }:
    let
      system = "aarch64-linux";
      buildPkgs = nixpkgs.legacyPackages.x86_64-linux;
      crossPkgs = buildPkgs.pkgsCross.aarch64-multiplatform;
      tbKernel = import ./pkgs/kernel { pkgs = crossPkgs; };
      unstablePkgs = nixpkgs-unstable.legacyPackages.${system};
      tbBaseModule = { ... }: {
        imports = [ ./base.nix ];
        _module.args = { inherit tbKernel unstablePkgs; };
      };
      tbFullModule = { ... }: {
        imports = [
          ./configuration.nix
          nix-flatpak.nixosModules.nix-flatpak
          qtengine.nixosModules.default
        ];
        _module.args = { inherit tbKernel unstablePkgs; };
      };
      tbOverlay = nixpkgs.lib.composeManyExtensions (
        (import ./config/system/core/overlays.nix { inherit unstablePkgs; }).nixpkgs.overlays
      );

      nixos = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [ tbFullModule ];
      };

      images = import ./images {
        inherit buildPkgs;
        lib = nixpkgs.lib;
        nixpkgsSrc = nixpkgs.outPath;
        nixpkgsUnstableSrc = nixpkgs-unstable.outPath;
        kernelSrc = nixos.config.boot.kernelPackages.kernel.src;
        kernel = nixos.config.boot.kernelPackages.kernel;
        initrd = "${nixos.config.system.build.initialRamdisk}/${nixos.config.system.boot.loader.initrdFile}";
        toplevel = nixos.config.system.build.toplevel;
        kernelParams = nixos.config.boot.kernelParams;
        systemdPackage = nixos.config.systemd.package;
      };
    in
    {
      nixosConfigurations.tb321fu = nixos;
      images.tb321fu = images;
      nixosModules.default = tbBaseModule;
      nixosModules.tb321fu = tbBaseModule;
      nixosModules.tb321fuFull = tbFullModule;
      overlays.default = tbOverlay;
    };
}
