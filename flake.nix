{
  description = "AMD XDNA NPU driver for NixOS — out-of-tree kernel module, firmware, and userspace tools";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs, ... }: {
    nixosModules.default = import ./module.nix;

    overlays.default = final: prev: {
      amdxdna-firmware = final.callPackage ./firmware.nix {};
      xrt-libs = final.callPackage ./xrt.nix {};
      fastflowlm = final.callPackage ./flm.nix {
        xrt-libs = final.xrt-libs;
      };
    };
  };
}
