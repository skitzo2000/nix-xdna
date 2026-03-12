{ config, lib, pkgs, ... }:

let
  cfg = config.hardware.amdnpu;
  amdxdna-module = pkgs.callPackage ./kernel.nix {
    kernel = config.boot.kernelPackages.kernel;
  };
  amdxdna-firmware = pkgs.callPackage ./firmware.nix {};
in
{
  options.hardware.amdnpu = {
    enable = lib.mkEnableOption "AMD NPU (XDNA2) support via out-of-tree xdna-driver";
  };

  config = lib.mkIf cfg.enable {
    # Out-of-tree kernel module
    boot.extraModulePackages = [ amdxdna-module ];

    # Force modprobe to use our out-of-tree module instead of the in-tree one.
    # The install directive intercepts "modprobe amdxdna" and insmod's our .ko directly.
    boot.extraModprobeConfig = ''
      install amdxdna ${pkgs.kmod}/bin/insmod /run/booted-system/kernel-modules/lib/modules/${config.boot.kernelPackages.kernel.modDirVersion}/extra/amdxdna.ko
    '';

    # Load our out-of-tree module
    boot.kernelModules = [ "amdxdna" ];

    # Firmware from AMD's amd-ipu-staging branch
    hardware.firmware = [ amdxdna-firmware ];

    # NPU DMA requires unlimited memlock
    security.pam.loginLimits = [
      { domain = "*"; type = "hard"; item = "memlock"; value = "unlimited"; }
      { domain = "*"; type = "soft"; item = "memlock"; value = "unlimited"; }
    ];
  };
}
