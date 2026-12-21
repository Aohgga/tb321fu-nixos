{
  description = "TB321FU host configuration";

  inputs = {
    tb321fu.url = "path:..";
    nixpkgs.follows = "tb321fu/nixpkgs";
    nixpkgs-unstable.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.xz";
    nix-flatpak.url = "github:gmodena/nix-flatpak/02656785ab214fa1c9655f1beaaf0269eeeec2ca";
    qtengine = {
      url = "github:kossLAN/qtengine/6b54ba521e96867fdf6af291d7cf5aaa2082c251";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, tb321fu, nixpkgs, nixpkgs-unstable, nix-flatpak, qtengine }:
    let
      system = "aarch64-linux";
      buildPkgs = nixpkgs.legacyPackages.x86_64-linux;
      unstablePkgs = nixpkgs-unstable.legacyPackages.${system};

      nixos = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = {
          inherit unstablePkgs;
          tb321fuSrc = tb321fu.outPath;
        };
        modules = [
          tb321fu.nixosModules.tb321fu
          ./configuration.nix
          nix-flatpak.nixosModules.nix-flatpak
          qtengine.nixosModules.default
        ];
      };

      images = import (tb321fu.outPath + "/images") {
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
    };
}
