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
      buildPkgs = nixpkgs.legacyPackages.${system};
      unstablePkgs = nixpkgs-unstable.legacyPackages.${system};

      qtengineModule = import (qtengine.outPath + "/nix/module.nix") (
        qtengine
        // {
          self = qtengine // {
            packages = nixpkgs.lib.genAttrs nixpkgs.lib.platforms.linux (system:
              let
                pkg = nixpkgs.legacyPackages.${system}.qtengine;
              in
              {
                default = pkg // {
                  # Nixpkgs ships only the Qt6 engine; keep the flake module's
                  # Qt5 package slot empty instead of building its Qt5 engine.
                  qt5 = nixpkgs.legacyPackages.${system}.runCommand
                    "qtengine-qt5-unavailable" { } ''
                      mkdir -p $out
                    '';
                };
              });
          };
        }
      );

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
          qtengineModule
        ];
      };

      nixosMinimal = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          tb321fu.nixosModules.tb321fu
          ./minimal.nix
        ];
      };

      configSource = builtins.path {
        path = tb321fu.outPath;
        name = "tb321fu-repo-source";
        filter = path: _type:
          let
            rel = nixpkgs.lib.removePrefix (toString tb321fu.outPath + "/") (toString path);
          in
            !(
              rel == ".git"
              || nixpkgs.lib.hasPrefix ".git/" rel
              || nixpkgs.lib.hasPrefix "images/out" rel
              || nixpkgs.lib.hasPrefix "images/release" rel
              || nixpkgs.lib.hasPrefix "result" rel
            );
      };

      mkImages = cfg: import (tb321fu.outPath + "/images") {
        inherit buildPkgs;
        lib = nixpkgs.lib;
        nixpkgsSrc = nixpkgs.outPath;
        nixpkgsUnstableSrc = nixpkgs-unstable.outPath;
        kernelSrc = cfg.config.boot.kernelPackages.kernel.src;
        kernel = cfg.config.boot.kernelPackages.kernel;
        initrd = "${cfg.config.system.build.initialRamdisk}/${cfg.config.system.boot.loader.initrdFile}";
        toplevel = cfg.config.system.build.toplevel;
        kernelParams = cfg.config.boot.kernelParams;
        systemdPackage = cfg.config.systemd.package;
        inherit configSource;
      };
      images = mkImages nixos;
      imagesMinimal = mkImages nixosMinimal;
    in
    {
      nixosConfigurations.tb321fu = nixos;
      nixosConfigurations.tb321fuMinimal = nixosMinimal;
      images.tb321fu = images;
      images.tb321fuMinimal = imagesMinimal;
    };
}
