# Plain (non-flake) base builder.  It intentionally has no user account; a
# personal configuration must add one before the system is usable.
{ nixpkgs ? import <nixpkgs> {}
, nixpkgsUnstable ? nixpkgs
, extraModules ? []
, extraSpecialArgs ? {}
, repoSource ? builtins.path {
    path = ./.;
    name = "tb321fu-nixos-config";
    filter = path: type:
      let
        rel = builtins.toString path;
      in
      !(builtins.match ".*/images/out.*" rel != null)
      && !(builtins.match ".*/images/out-backup.*" rel != null)
      && !(builtins.match ".*/\\.git/.*" rel != null)
      && !(builtins.match ".*/result.*" rel != null)
      && !(builtins.match ".*/images/.*\\.(img|simg)" rel != null);
  }
}:
let
  nixpkgsPath =
    if builtins.isAttrs nixpkgs then
      if nixpkgs ? outPath then nixpkgs.outPath
      else if nixpkgs ? path then nixpkgs.path
      else nixpkgs
    else nixpkgs;
  unstablePath =
    if builtins.isAttrs nixpkgsUnstable then
      if nixpkgsUnstable ? outPath then nixpkgsUnstable.outPath
      else if nixpkgsUnstable ? path then nixpkgsUnstable.path
      else nixpkgsUnstable
    else nixpkgsUnstable;

  buildPkgs = import nixpkgsPath { system = "x86_64-linux"; };
  crossPkgs = buildPkgs.pkgsCross.aarch64-multiplatform;

  kernelSource = builtins.path {
    path = ./pkgs/kernel;
    name = "tb321fu-kernel-source";
  };
  tbKernel = import (kernelSource + "/default.nix") { pkgs = crossPkgs; };

  nixos = import (nixpkgsPath + "/nixos/lib/eval-config.nix") {
    system = "aarch64-linux";
    specialArgs = { inherit tbKernel; } // extraSpecialArgs;
    modules = [ ./base ] ++ extraModules;
  };

  images = import ./images {
    buildPkgs = buildPkgs;
    lib = buildPkgs.lib;
    nixpkgsSrc = nixpkgsPath;
    nixpkgsUnstableSrc = unstablePath;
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
  system = nixos;
  images = images;
}
