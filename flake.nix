{
  description = "A very basic flake";

  inputs = {
    # Stable is the base: kernel, drivers, systemd and the whole graphical
    # session (Hyprland, portals, Qt, Quickshell) move together on it.
    # Leaf apps that benefit from a rolling release come from pkgs.unstable,
    # picked one by one (see the overlay below and packages/graphical.nix).
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    # aseprite is unfree, so no cache ever has it and it recompiles (with
    # its bundled skia) on every nixpkgs bump. Pin it to its own nixpkgs and
    # only move this when a newer aseprite is wanted.
    nixpkgs-aseprite.url = "github:nixos/nixpkgs/b1b875982b17dabde9b4a37f3e229e74913e6db3";
    # mcp-proxy 0.13.0 pins mcp<2, and unstable moved mcp to 2.x (2026-10-23),
    # so it fails its runtime-deps check there. Taken from the last unstable
    # that built it, which cache.nixos.org has; drop this once nixpkgs' own
    # mcp-proxy builds again.
    nixpkgs-mcp-proxy.url = "github:nixos/nixpkgs/09063bd1f2b36fd9fd793c36dfade7bd40a93dfc";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    zen-browser.url = "github:youwen5/zen-browser-flake";
    zen-browser.inputs.nixpkgs.follows = "nixpkgs-unstable";
    helium-browser = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    codex-cli-nix = {
      url = "github:sadjow/codex-cli-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    marcel = {
      url = "github:berker-z/marcel";
    };
    # Copland's agent box. The lock holds the commit; move it with
    # `nix flake update copland`. Not following nixpkgs: copland pins its
    # own nixpkgs and crane, so its compiled dependencies match
    # copland.cachix.org (profiles/system/base.nix). The box itself is built
    # against this nixpkgs (lib.mkCopland below), so it shares a glibc with
    # the GPU driver it loads.
    copland.url = "github:berker-z/copland";
    # Not following nixpkgs: hyprhands is built from source, and following
    # meant rebuilding it on every nixpkgs bump rather than only when
    # hyprhands itself changes. Its runtime tools are a PATH suffix behind
    # the system's own, so the separate pin is harmless.
    hyprhands.url = "github:berker-z/hyprhands";
    # The bar and desktop shell, its own repo since it moved out of
    # modules/quickshell. Follows nixpkgs so it runs on the same Quickshell
    # the rest of the system has.
    cornice = {
      url = "github:berker-z/cornice";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # hermes-agent patches patchelf with a fix written for 0.19.2, and unstable
    # went back to patchelf 0.15.2 (2026-11-07), so the patch fails to apply.
    # Held on the last unstable it built against; drop this once hermes'
    # nix/pm-packages.nix stops patching or nixpkgs moves past 0.15.2.
    nixpkgs-hermes.url = "github:nixos/nixpkgs/3ec636362e1816bc2f0888fa0fa2c69f1bc9e504";
    hermes-agent = {
      url = "github:NousResearch/hermes-agent";
      inputs.nixpkgs.follows = "nixpkgs-hermes";
    };
    # herdr's source flake has no binary cache, so it compiled Rust + Zig on
    # every update. herdr-nix wraps the prebuilt release binaries and is served
    # from herdr.cachix.org (see profiles/system/base.nix). Its nixpkgs is
    # deliberately not overridden so the store paths match that cache.
    herdr.url = "github:herdrdev/herdr-nix";
    yorha.url = "github:berker-z/yorha-flake";

    home-manager = {
      url = "github:nix-community/home-manager?ref=release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    obsidian-extensions = {
      url = "github:karaolidis/nix-obsidian-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {
    self,
    nixpkgs,
    nixpkgs-aseprite,
    home-manager,
    nixos-hardware,
    zen-browser,
    helium-browser,
    rust-overlay,
    yorha,
    codex-cli-nix,
    marcel,
    ...
  }: let
    asepritePkgs = import nixpkgs-aseprite {
      system = "x86_64-linux";
      config.allowUnfree = true;
    };

    overlays = [
      # pkgs.unstable: the rolling package set, used explicitly per package
      # (pkgs.unstable.foo). Deliberately not layered over the base, so stable
      # packages never rebuild against unstable dependencies.
      (final: _prev: {
        unstable = import inputs.nixpkgs-unstable {
          system = final.stdenv.hostPlatform.system;
          config.allowUnfree = true;
        };
      })
      rust-overlay.overlays.default
      codex-cli-nix.overlays.default
      inputs.obsidian-extensions.overlays.default
      (final: prev: {
        # codex-cli-nix asks for libz, which nixpkgs now aliases to zlib
        # with a warning on every eval.
        codex = prev.codex.override {libz = final.zlib;};

        # gnome-desktop 51 dropped the RR API from GnomeDesktop-3.0, but the
        # typelib still loads, so lutris 0.5.22 crashes on startup calling
        # GnomeDesktop.RRScreen. Only use it when present (falls back to the
        # xrandr display manager). Drop once lutris handles this upstream.
        lutris-unwrapped = prev.lutris-unwrapped.overridePythonAttrs (old: {
          postPatch =
            (old.postPatch or "")
            + ''
              substituteInPlace lutris/util/display.py \
                --replace-fail 'LIB_GNOME_DESKTOP_AVAILABLE = True' \
                  'LIB_GNOME_DESKTOP_AVAILABLE = hasattr(GnomeDesktop, "RRScreen")'
            '';
        });

        hermes-agent-full =
          inputs.hermes-agent.packages.${final.stdenv.hostPlatform.system}.minimal.override
          {
            # This nixpkgs' stdenv, not nixpkgs-hermes', so it links the
            # system's glibc.
            stdenv = final.stdenv;
            # Upstream ships no binary cache, so every group here is built
            # locally on each hermes or nixpkgs bump. Keep it to what is used:
            # tts/stt go through OpenAI (core), memory is core. `wake` would be
            # nice but its tflite-runtime has no wheel for nixpkgs' Python.
            extraDependencyGroups = [
              "anthropic"
              "firecrawl"
              "messaging"
            ];
          };
        hermes-agent-desktop = final.hermes-agent-full.hermesDesktop;
      })
      (final: _prev: {
        # Marcel itself is installed and integrated through
        # marcel.homeManagerModules.default (see profiles/home/workstation.nix).
        # The module builds Marcel against this nixpkgs on top of Marcel's
        # cached, compiled dependencies. This binding exists for
        # scripts/updateio.sh, which checks those are in the binary cache
        # before rebuilding.
        marcel-deps = marcel.packages.${final.stdenv.hostPlatform.system}.marcel-deps;
      })
      (final: _prev: {
        hyprhands = inputs.hyprhands.packages.${final.stdenv.hostPlatform.system}.default;
      })
      (final: _prev: {
        # The box, the daemon and the tray, with their launcher entries,
        # built against this nixpkgs on top of Copland's cached, compiled
        # dependencies (the module's default too). copland-deps exists for
        # scripts/updateio.sh, which checks those are cached first.
        copland = inputs.copland.lib.mkCopland final;
        copland-deps = inputs.copland.packages.${final.stdenv.hostPlatform.system}.deps;
      })
      (_final: _prev: {
        aseprite = asepritePkgs.aseprite;
        mcp-proxy = inputs.nixpkgs-mcp-proxy.legacyPackages.x86_64-linux.mcp-proxy;
      })
    ];

    wiredPublicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILN38WfMRFyT3mTQDddh+8i88V6/v0LcIplM9mnRbrQF nixos-to-wired";

    repoSnapshot = builtins.path {
      path = self.outPath;
      name = "wired-dotfiles-snapshot";
      filter = path: type: let
        name = builtins.baseNameOf path;
      in
        type
        != "symlink"
        && name != ".git"
        && name != ".direnv"
        && name != "result"
        && name != "secrets.nix"
        && !(nixpkgs.lib.hasSuffix ".key" name)
        && !(nixpkgs.lib.hasSuffix ".pem" name);
    };

    mkSystem = {
      hostName,
      primaryUser,
      extraModules ? [],
    }:
      nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {inherit inputs primaryUser;};
        modules =
          [
            yorha.nixosModules.yorha-grub-theme
            ./hosts/${hostName}/default.nix
            {nixpkgs.overlays = overlays;}
            # The commit this system was built from (`nixos-version
            # --configuration-revision`); cornice compares it with the repo
            # to show when the running system is behind.
            {system.configurationRevision = self.rev or self.dirtyRev or null;}
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "backup";
              home-manager.overwriteBackup = true; #THANK GOD FOR THIS
              home-manager.extraSpecialArgs = {inherit primaryUser;};
              home-manager.users.${primaryUser} = import ./hosts/${hostName}/home.nix;
              home-manager.sharedModules = [
                helium-browser.homeModules.default
                marcel.homeManagerModules.default
                # programs.cornice: the bar, its `cornice` command and Hyprland fragment.
                inputs.cornice.homeManagerModules.default
                # services.copland: the daemon (and tray) as user services; off unless a host enables it.
                inputs.copland.homeManagerModules.default
              ];
            }
          ]
          ++ extraModules;
      };

    wiredBootstrap = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = {inherit repoSnapshot wiredPublicKey;};
      modules = [./installer/wired-bootstrap.nix];
    };

    wiredInstaller = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = {inherit repoSnapshot wiredBootstrap wiredPublicKey;};
      modules = [./installer/wired-installer.nix];
    };
  in {
    nixosConfigurations = {
      nixos = mkSystem {
        hostName = "nixos";
        primaryUser = "berkerz";
        extraModules = [];
      };

      laptop = mkSystem {
        hostName = "laptop";
        primaryUser = "berkerz";
        extraModules = [
          nixos-hardware.nixosModules.asus-zephyrus-ga401
        ];
      };

      wired = mkSystem {
        hostName = "wired";
        primaryUser = "berkerz";
        extraModules = [];
      };
    };

    packages.x86_64-linux = {
      wired-bootstrap = wiredBootstrap.config.system.build.toplevel;
      wired-installer = wiredInstaller.config.system.build.isoImage;
    };

    devShells = nixpkgs.lib.genAttrs ["x86_64-linux"] (system: let
      pkgs = import nixpkgs {
        inherit system overlays;
      };

      myBuildInputs = with pkgs; [
        (rust-bin.stable.latest.default.override {extensions = ["rust-src"];})
        cargo
        gcc
        clang
        pkg-config
        cmake

        expat
        fontconfig
        freetype
        freetype.dev
        libGL
        vulkan-loader
        libx11
        libxcursor
        libxi
        libxrandr
        wayland
        libxkbcommon
      ];
    in {
      rusticed = pkgs.mkShell {
        buildInputs = myBuildInputs;
        LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath myBuildInputs;
      };
    });
  };
}
