{ lib, stdenv, requireFile, autoPatchelfHook, dpkg, makeWrapper
, xrt-libs, ffmpeg_6, boost183, fftwFloat, readline, curl, util-linux
}:

stdenv.mkDerivation {
  pname = "fastflowlm";
  version = "0.9.35";

  src = requireFile {
    name = "fastflowlm_0.9.35_ubuntu24.04_amd64.deb";
    hash = "sha256-kK7CzJeVQEDPr7kiTWdIhZAKxqTtSOJnKQymBIUgcE8=";
    message = ''
      FastFlowLM is proprietary AMD software.
      Download the .deb and add it to the Nix store:
        nix-store --add-fixed sha256 /path/to/fastflowlm_0.9.35_ubuntu24.04_amd64.deb
    '';
  };

  nativeBuildInputs = [ autoPatchelfHook dpkg makeWrapper ];
  buildInputs = [
    stdenv.cc.cc.lib   # libstdc++, libgomp
    xrt-libs            # libxrt_coreutil.so.2
    ffmpeg_6.lib        # libavformat.so.60, libavcodec.so.60, etc.
    boost183            # libboost_program_options.so.1.83.0
    fftwFloat           # libfftw3f.so.3
    readline            # libreadline.so.8
    curl                # libcurl.so.4
    util-linux.lib      # libuuid.so.1
  ];

  unpackPhase = ''
    dpkg-deb -x $src .
  '';

  installPhase = ''
    mkdir -p $out/bin $out/lib $out/share/flm

    # Binary
    cp opt/fastflowlm/bin/flm $out/bin/.flm-unwrapped

    # Model runtime .so files (dlopen'd at runtime)
    cp -a opt/fastflowlm/lib/*.so $out/lib/

    # xclbin files and model_list.json
    cp -r opt/fastflowlm/share/flm/* $out/share/flm/

    # Wrapper ensures FLM finds its model .so files and data
    makeWrapper $out/bin/.flm-unwrapped $out/bin/flm \
      --prefix LD_LIBRARY_PATH : "$out/lib" \
      --set FLM_CONFIG_PATH "$out/share/flm/model_list.json" \
      --set FLM_XCLBIN_PATH "$out/share/flm/xclbins" \
      --set AMD_NPU_SDK_PATH "${xrt-libs}"
  '';

  meta = {
    description = "FastFlowLM — AMD NPU inference runtime";
    homepage = "https://huggingface.co/FastFlowLM";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
