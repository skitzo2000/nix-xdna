{ lib, stdenv, fetchFromGitHub, kernel }:

stdenv.mkDerivation {
  pname = "amdxdna";
  version = "0-unstable-2026-03-12";

  src = fetchFromGitHub {
    owner = "amd";
    repo = "xdna-driver";
    rev = "b7fdcc459a5e35111dc2db2194cf9ec3cda6eeef";
    sha256 = "0s81xmid2asjm5lckh506vdh9haw2bxyzsaqys4ppv436j0sxigh";
  };

  sourceRoot = "source/src/driver/amdxdna";

  postUnpack = ''
    chmod -R u+w source
  '';

  nativeBuildInputs = kernel.moduleBuildDependencies;

  # configure_kernel.sh probes kernel headers to generate config_kernel.h.
  # It needs /proc/config.gz or a boot config, and a working kernel build tree.
  preBuild = ''
    # Provide include paths the Kbuild expects
    mkdir -p ../../include/uapi
    cp -r $src/src/include/uapi/drm_local ../../include/uapi/

    # configure_kernel.sh hardcodes KERNEL_CMN="/lib/modules/$VER/source"
    # which doesn't exist in the Nix sandbox. Patch the copy to accept it
    # from the environment instead, then point it at the NixOS kernel source.
    cp $src/src/driver/tools/configure_kernel.sh $TMPDIR/configure_kernel.sh
    sed -i 's|KERNEL_CMN="''${KERNEL_DIR}/source"|KERNEL_CMN="''${KERNEL_CMN:-''${KERNEL_DIR}/source}"|' $TMPDIR/configure_kernel.sh

    export KERNEL_SRC=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build
    export KERNEL_CMN=${kernel.dev}/lib/modules/${kernel.modDirVersion}/source
    export KERNEL_VER=${kernel.modDirVersion}
    export OUT=config_kernel.h
    bash $TMPDIR/configure_kernel.sh

    # kernel.makeFlags includes O=$(buildRoot) and --eval=undefine modules
    # which break out-of-tree builds (O= empties output dir, --eval has spaces).
    # Filter to just the toolchain variables (CC, LD, AR, etc.).
    makeFlagsArray+=(
      ${lib.concatMapStringsSep " " (f: "\"${f}\"")
        (lib.filter (f: !(lib.hasPrefix "O=" f || lib.hasPrefix "--eval=" f)) kernel.makeFlags)}
      "-C" "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
      "M=$(pwd)"
      "OFT_CONFIG_AMDXDNA_PCI=y"
      "CFLAGS_MODULE=-DAMDXDNA_DEVEL"
      "modules"
    )
  '';

  installPhase = ''
    install -D amdxdna.ko $out/lib/modules/${kernel.modDirVersion}/extra/amdxdna.ko
  '';

  meta = {
    description = "AMD XDNA driver for Ryzen AI NPUs (out-of-tree)";
    homepage = "https://github.com/amd/xdna-driver";
    license = lib.licenses.gpl2Only;
    platforms = [ "x86_64-linux" ];
  };
}
