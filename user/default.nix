{ nixpkgs ? <nixpkgs>, nixpkgsUnstable ? <nixpkgs-unstable> }:
(import ./result.nix { inherit nixpkgs nixpkgsUnstable; }).system
