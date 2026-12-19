{ unstablePkgs, ... }:
{
  nixpkgs.overlays = [
    (final: prev: {
      zen-browser = final.callPackage ../../../pkgs/zen/package.nix { };
    })
    (final: prev: {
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
        splayer-next
        ;
    })
    # libbpf-sys fails to compile its vendored C library with GCC 16 on
    # aarch64. Use the LLVM toolchain that is already used for the BPF
    # object build.
    (final: prev: {
      scx = prev.scx // {
        rustscheds = prev.scx.rustscheds.overrideAttrs (old: {
          env = (old.env or {}) // {
            CC = "${final.clang}/bin/clang";
            HOST_CC = "${final.clang}/bin/clang";
            CC_aarch64_unknown_linux_gnu = "${final.clang}/bin/clang";
            CFLAGS = "-include ${final.linuxHeaders}/include/linux/types.h -I${final.linuxHeaders}/include";
            CFLAGS_aarch64_unknown_linux_gnu = "-include ${final.linuxHeaders}/include/linux/types.h -I${final.linuxHeaders}/include";
            HOST_CFLAGS = "-include ${final.linuxHeaders}/include/linux/types.h -I${final.linuxHeaders}/include";
          };
        });
      };
    })
  ];
}
