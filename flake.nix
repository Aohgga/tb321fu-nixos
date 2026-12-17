{
  description = "NixOS 26.11 for the Lenovo Legion Y700 2025 (TB321FU / SM8650)";

  # The channel tarball is a flake input to avoid depending on GitHub access
  # from the build machine. NixOS 26.11 is the release both Denial and
  # Droidloom document as supported.
  inputs.nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.xz";
  # Only the standalone user applications on the tablet come from unstable;
  # this lets them use NixOS's aarch64 binary cache instead of compiling
  # large C++/Flutter apps under qemu on the x86_64 build host.
  inputs.nixpkgs-unstable.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.xz";
  # DSH is built for the tablet from the same pinned revision as the host
  # configuration.  Its upstream CI builds aarch64-linux packages; keeping
  # the pin here makes the tablet package reproducible.
  inputs.deepseek-harness = {
    url = "github:moraxyc/deepseek-harness.nix/d864658ffcbc2515dcb13e94bee0977ad198b8ba";
    inputs.nixpkgs.follows = "nixpkgs-unstable";
  };
  inputs.nixkits = {
    url = "github:Kihara777/NixKits/b9686774f6a5fa88e1efaf04d24ec7b194b4eaa9";
    inputs.nixpkgs.follows = "nixpkgs-unstable";
  };

  outputs =
    { self, nixpkgs, nixpkgs-unstable, deepseek-harness, nixkits }:
    let
      hostSystem = "aarch64-linux";
      buildSystem = "x86_64-linux";

      # The kernel is cross-compiled on x86_64. The resulting package is used
      # by the native aarch64 NixOS system (see user/).
      buildPkgs = nixpkgs.legacyPackages.${buildSystem};
      crossPkgs = buildPkgs.pkgsCross.aarch64-multiplatform;
      # Keep the kernel input independent of the rest of the repository.
      # Editing the tablet's system configuration must not change the kernel
      # derivation, otherwise a local nixos-rebuild would try to rebuild the
      # x86_64 cross-compiled kernel on the tablet.
      kernelSource = builtins.path {
        path = ./pkgs/kernel;
        name = "tb321fu-kernel-source";
      };
      tbKernel = import "${kernelSource}/default.nix" { pkgs = crossPkgs; };
      repoSource = builtins.path {
        path = ./.;
        name = "tb321fu-nixos-config";
        filter =
          path: type:
          let
            rel = nixpkgs.lib.removePrefix (toString ./. + "/") (toString path);
          in
          !(nixpkgs.lib.hasPrefix "images/out" rel)
          && !(nixpkgs.lib.hasPrefix "images/out-backup" rel)
          && !(nixpkgs.lib.hasPrefix ".git/" rel)
          && !(nixpkgs.lib.hasPrefix "result" rel)
          && !(
            nixpkgs.lib.hasPrefix "images/" rel
            && (nixpkgs.lib.hasSuffix ".img" rel || nixpkgs.lib.hasSuffix ".simg" rel)
          );
      };
      unstablePkgs = nixpkgs-unstable.legacyPackages.${hostSystem};
      unstableAppsOverlay = final: prev: {
        inherit (unstablePkgs)
          luciole
          umbriel
          noctalia
          noctalia-greeter
          xdg-desktop-portal-umbriel
          gamescope
          yazi
          fastfetch
          btop
          swayimg
          mpv
          kitty
          ;
      };

      dsh = import ./pkgs/dsh.nix {
        # The host DSH runs on nixos-unstable; matching its nixpkgs lets the
        # tablet use DSH's aarch64 binary cache instead of compiling Node/Rust
        # under qemu.
        pkgs = nixpkgs-unstable.legacyPackages.${hostSystem};
        dshSrc = deepseek-harness;
        nixkitsSrc = nixkits;
      };

      nixos = nixpkgs.lib.nixosSystem {
        system = hostSystem;
        specialArgs = { inherit tbKernel dsh; };
        modules = [
          ./user
          { nixpkgs.overlays = [ unstableAppsOverlay ]; }
        ];
      };

      images = import ./images {
        buildPkgs = buildPkgs;
        lib = nixpkgs.lib;
        nixpkgsSrc = nixpkgs.outPath;
        nixpkgsUnstableSrc = nixpkgs-unstable.outPath;
        kernelSrc = nixos.config.boot.kernelPackages.kernel.src;
        kernel = nixos.config.boot.kernelPackages.kernel;
        initrd = "${nixos.config.system.build.initialRamdisk}/${nixos.config.system.boot.loader.initrdFile}";
        toplevel = nixos.config.system.build.toplevel;
        kernelParams = nixos.config.boot.kernelParams;
        systemdPackage = nixos.config.systemd.package;
        repoSource = repoSource;
      };
    in
    {
      packages.${buildSystem} = {
        tb321fu-kernel = tbKernel;
      };

      packages.${hostSystem} = {
        tb321fu-kernel = tbKernel;
        denial = import ./pkgs/denial { pkgs = nixpkgs.legacyPackages.${hostSystem}; };
        denial-apps = import ./pkgs/denial-apps { pkgs = nixpkgs.legacyPackages.${hostSystem}; };
        droidloom = import ./pkgs/droidloom { pkgs = nixpkgs.legacyPackages.${hostSystem}; };
        tb321fu-sensors = import ./pkgs/tb321fu-sensors { pkgs = nixpkgs.legacyPackages.${hostSystem}; };
        tb321fu-haptics = import ./pkgs/tb321fu-haptics { pkgs = nixpkgs.legacyPackages.${hostSystem}; };
        dsh = dsh;
        denial-steam = nixpkgs.legacyPackages.${hostSystem}.callPackage ./pkgs/denial-steam { };
        firmware = nixpkgs.legacyPackages.${hostSystem}.callPackage ./pkgs/firmware { };
        flclash = nixpkgs.legacyPackages.${hostSystem}.callPackage ./pkgs/flclash { };
        luciole = nixpkgs.legacyPackages.${hostSystem}.callPackage ./pkgs/luciole { };
        mouselook = nixpkgs.legacyPackages.${hostSystem}.callPackage ./pkgs/mouselook { };
        pingfang = nixpkgs.legacyPackages.${hostSystem}.callPackage ./pkgs/pingfang { };
        plymouth-theme = import ./pkgs/plymouth-theme { pkgs = nixpkgs.legacyPackages.${hostSystem}; };
        steinerd-bridge = import ./pkgs/steinerd-bridge { pkgs = nixpkgs.legacyPackages.${hostSystem}; };
        zen = nixpkgs.legacyPackages.${hostSystem}.callPackage ./pkgs/zen/package.nix { };
      };

      nixosConfigurations.tb321fu = nixos;

      images.tb321fu = {
        inherit (images) rootfs super boot;
      };
    };
}
