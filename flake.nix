{
  description = "AMD XDNA NPU driver for NixOS — out-of-tree kernel module and firmware";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs, ... }: {
    nixosModules.default = import ./module.nix;

    overlays.default = final: prev: {
      amdxdna-firmware = final.callPackage ./firmware.nix {};
    };
  };
}
