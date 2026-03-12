# nix-xdna

NixOS support for AMD Ryzen AI NPUs using AMD's out-of-tree XDNA driver.

## Why this exists

I was inspired by the recent [Lemonade](https://github.com/lemonade-sdk/lemonade) drop to put the NPU in my Lenovo ThinkPad T14 Gen 6 (Ryzen AI 350) to work. Turns out, getting the NPU functional on Linux right now is... an adventure. The mainline kernel has an `amdxdna` driver, but the firmware shipped in `linux-firmware` is either empty stubs or protocol-incompatible with it. The out-of-tree driver from AMD works, but building it on NixOS requires some gymnastics.

So I wrote this flake to handle all of that — kernel module build, firmware fetch, and NixOS integration — while we wait for kernel 7.x to ship with proper support baked in.

## Supported hardware

| Processor | Codename | PCI ID | Status |
|-----------|----------|--------|--------|
| Ryzen AI 300-series | Strix Point | `1022:17f0` rev 10 | Supported |
| Ryzen AI 300-series | Strix Point | `1022:17f0` rev 11 | Supported |
| Ryzen AI 300-series | Krackan Point | `1022:17f0` rev 20 | Supported |
| Ryzen AI 7000/8000 | Phoenix / Hawk Point | `1022:1502` | Supported |
| Ryzen AI Max 300 | Strix Halo | `1022:17f1` | Not yet tested |

## Quick start

Add the flake input and enable the module:

```nix
# flake.nix
{
  inputs.nix-xdna = {
    url = "github:skitzo2000/nix-xdna";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, nix-xdna, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      modules = [
        nix-xdna.nixosModules.default
        {
          hardware.amdnpu.enable = true;
        }
      ];
    };
  };
}
```

Rebuild and reboot:

```bash
sudo nixos-rebuild switch --flake .#myhost
reboot
```

After reboot, verify:

```bash
ls /dev/accel/          # Should show accel0
dmesg | grep amdxdna    # Should show successful probe
```

## What it does

When `hardware.amdnpu.enable = true`, the module:

- Builds AMD's out-of-tree `amdxdna.ko` kernel module against your kernel
- Installs NPU firmware (`npu.dev.sbin`) from AMD's staging branch
- Blacklists the broken in-tree `amdxdna` module so the out-of-tree one loads
- Sets unlimited memlock limits (required for NPU DMA)

## Using the NPU

Once `/dev/accel/accel0` appears, you can run LLMs on the NPU using:

- **[Lemonade Server](https://github.com/lemonade-sdk/lemonade)** — OpenAI-compatible API with automatic NPU/GPU/CPU backend selection
- **[FastFlowLM](https://github.com/FastFlowLM/FastFlowLM)** — Ollama-style CLI purpose-built for AMD NPUs

Both work well in Docker containers with `--device=/dev/accel --device=/dev/dri` passthrough.

## Kernel compatibility

The out-of-tree driver supports Linux 6.10+. It has been tested with:

- CachyOS kernel 6.19.x (zen4 variant)

The driver's `configure_kernel.sh` performs compile-time feature detection, so it adapts to API changes across kernel versions automatically.

## Updating firmware

Firmware URLs and versions come from AMD's [`tools/info.json`](https://github.com/amd/xdna-driver/blob/main/tools/info.json). To update, check that file for new versions and update the URLs and hashes in `firmware.nix`.

## License

The kernel module source is GPL-2.0 (AMD's license). Firmware binaries are distributed by AMD under their own terms. This flake packaging is MIT.
