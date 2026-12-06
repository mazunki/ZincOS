{
  description = "ZincOS: a unikernel in zig";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
  let
    forAllSystems = nixpkgs.lib.genAttrs nixpkgs.lib.systems.flakeExposed;
  in
  {
    devShells = forAllSystems (system:
    let
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      default = pkgs.mkShell {
        packages = [
          pkgs.nil pkgs.nixd
          pkgs.zig_0_17 pkgs.zls_0_17

          pkgs.qemu
          pkgs.execline
          pkgs.lldb pkgs.gdb
          pkgs.llvm
        ];

        shellHook = ''
          root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
          export ZIG_LOCAL_CACHE_DIR="$root/.zig-cache"
          export PATH="$root/zincos/tools:$PATH"
        '';
      };
    });
  };
}
