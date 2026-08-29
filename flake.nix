{
  description = "CodeBuddy Code — Tencent's AI coding agent for the terminal";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs = {
    self,
    nixpkgs,
  }: let
    systems = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    forAllSystems = nixpkgs.lib.genAttrs systems;
  in {
    packages = forAllSystems (system: let
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true; # codebuddy-code license is unfree
      };
    in {
      default = pkgs.buildNpmPackage {
        pname = "codebuddy";
        version = "2.141.0";
        src = ./.;

        nodejs = pkgs.nodejs_22;

        npmDepsHash = "sha256-lNcuxIKndHU+SmqvTC3bniEq88mCoPWTOWJbKwQTkKY=";

        # The wrapper repo has no build script; @tencent-ai/codebuddy-code
        # ships prebuilt, self-contained bundles.
        dontNpmBuild = true;

        # Patch prebuilt native artifacts: @lydell/node-pty prebuilds
        # (pty.node) and vendored ripgrep binaries (rg, ripgrep.node).
        nativeBuildInputs = [pkgs.autoPatchelfHook];
        buildInputs = [
          pkgs.libgcc # libgcc_s.so.1
          pkgs.gcc.cc.lib # libstdc++.so.6
        ];

        postInstall = ''
          pkgdir="$out/lib/node_modules/codebuddy/node_modules/@tencent-ai/codebuddy-code"
          mkdir -p "$out/bin"
          # Upstream maps codebuddy, codebuddy-code and cbc to the same launcher.
          for b in codebuddy codebuddy-code cbc; do
            makeWrapper "${pkgs.lib.getExe pkgs.nodejs_22}" "$out/bin/$b" \
              --add-flags "$pkgdir/bin/codebuddy"
          done
          makeWrapper "${pkgs.lib.getExe pkgs.nodejs_22}" "$out/bin/cbc-prewarm" \
            --add-flags "$pkgdir/bin/cbc-prewarm"
        '';

        meta = {
          description = "Tencent CodeBuddy Code — AI coding agent for the terminal";
          homepage = "https://cnb.cool/codebuddy/codebuddy-code";
          license = nixpkgs.lib.licenses.unfree;
          mainProgram = "codebuddy";
          platforms = systems;
        };
      };
    });

    apps = forAllSystems (system: {
      default = {
        type = "app";
        program = "${self.packages.${system}.default}/bin/codebuddy";
      };
    });
  };
}
