{ config, lib, pkgs, ... }:

let
  cfg = config.hardware.amdnpu;
  amdxdna-module = pkgs.callPackage ./kernel.nix {
    kernel = config.boot.kernelPackages.kernel;
  };
  amdxdna-firmware = pkgs.callPackage ./firmware.nix {};
  xrt-libs = pkgs.callPackage ./xrt.nix {};
  flm = pkgs.callPackage ./flm.nix { inherit xrt-libs; };
in
{
  options.hardware.amdnpu = {
    enable = lib.mkEnableOption "AMD NPU (XDNA2) support via out-of-tree xdna-driver";

    flm.enable = lib.mkEnableOption "FastFlowLM NPU inference runtime";
  };

  config = lib.mkIf cfg.enable {
    # Out-of-tree kernel module
    boot.extraModulePackages = [ amdxdna-module ];

    # Force modprobe to use our out-of-tree module instead of the in-tree one.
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

    # FastFlowLM + XRT userspace
    environment.systemPackages = lib.mkIf cfg.flm.enable [ flm ];

    # XRT's libxrt_coreutil.so stat-checks for libxrt_core.so at the
    # Debian multiarch path. Create FHS compat symlinks so it finds them.
    system.activationScripts.xrt-fhs-compat = lib.mkIf cfg.flm.enable ''
      mkdir -p /usr/lib/x86_64-linux-gnu
      for f in ${xrt-libs}/lib/*.so*; do
        ln -sfn "$f" "/usr/lib/x86_64-linux-gnu/$(basename "$f")"
      done
    '';
  };
}
