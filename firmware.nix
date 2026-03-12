{ lib, fetchurl, runCommand }:

# Firmware binaries from AMD's amd-ipu-staging branch.
# The out-of-tree xdna-driver expects files named "npu.dev.sbin" — distinct
# from the mainline "npu.sbin" shipped in linux-firmware (which is either
# empty or protocol-incompatible with the out-of-tree module).

let
  firmwares = [
    {
      name = "npu4";  # Strix Point (17f0 rev 10) — also used by Krackan Point (rev 20)
      pciDir = "17f0_10";
      url = "https://gitlab.com/kernel-firmware/drm-firmware/-/raw/amd-ipu-staging/amdnpu/17f0_10/npu.sbin.255.0.11.69";
      sha256 = "0xkkfvy4z69l6g7hcgj56kbnkrs4mcd0cm7nllmgrqcn84jdyf2l";
    }
    {
      name = "npu5";  # Strix Point (17f0 rev 11)
      pciDir = "17f0_11";
      url = "https://gitlab.com/kernel-firmware/drm-firmware/-/raw/amd-ipu-staging/amdnpu/17f0_11/npu.sbin.255.0.11.71";
      sha256 = "0jr3yxh8dg5iycwl3smpxlapg1142drvd8apqzq2djx3cp6n5hdr";
    }
    {
      name = "npu1";  # Phoenix / Hawk Point (1502)
      pciDir = "1502_00";
      url = "https://gitlab.com/kernel-firmware/drm-firmware/-/raw/amd-ipu-staging/amdnpu/1502_00/npu.sbin.1.5.5.391";
      sha256 = "17pv10cf7ij34gb882bwnq5z0aam8siyasgs2c1a9kn6jpxzjgyi";
    }
  ];

  fetchedFirmwares = map (fw: {
    inherit (fw) pciDir;
    src = fetchurl {
      inherit (fw) url sha256;
      name = "npu.dev.sbin-${fw.name}";
    };
  }) firmwares;

in runCommand "amdxdna-firmware" {} ''
  ${lib.concatMapStringsSep "\n" (fw: ''
    mkdir -p $out/lib/firmware/amdnpu/${fw.pciDir}
    cp ${fw.src} $out/lib/firmware/amdnpu/${fw.pciDir}/npu.dev.sbin
  '') fetchedFirmwares}

  # 17f0_20 (Krackan Point rev 20) uses the same firmware as 17f0_10
  mkdir -p $out/lib/firmware/amdnpu/17f0_20
  cp $out/lib/firmware/amdnpu/17f0_10/npu.dev.sbin $out/lib/firmware/amdnpu/17f0_20/npu.dev.sbin
''
