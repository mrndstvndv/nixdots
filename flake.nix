{
  description = "Example nix-darwin system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    neru.url = "github:y3owk1n/neru";
    neru.inputs.nixpkgs.follows = "nixpkgs";
    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
    nix-homebrew.inputs.brew-src.url = "github:Homebrew/brew/7.0.15";
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
    homebrew-smctemp = {
      url = "github:narugit/homebrew-tap";
      flake = false;
    };
    homebrew-egoist = {
      url = "github:egoist/homebrew-tap";
      flake = false;
    };
    homebrew-thermalforge = {
      url = "github:ProducerGuy/homebrew-tap";
      flake = false;
    };
    homebrew-nikitabobko = {
      url = "github:nikitabobko/homebrew-tap";
      flake = false;
    };


    piAgent = {
      url = "github:mrndstvndv/pi-coding-agent-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixcord = {
      url = "github:4evy/nixcord";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nixpkgs-packages.follows = "nixpkgs";
      inputs.nixpkgs-ci.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
      inputs.nix-darwin.follows = "nix-darwin";
    };

  };

   outputs = inputs@{ self, nix-darwin, nixpkgs, neru, home-manager, nix-homebrew, homebrew-core, homebrew-cask, homebrew-smctemp, homebrew-egoist, homebrew-thermalforge, homebrew-nikitabobko, piAgent ? null, nixcord }:
   let
      supportedStandaloneHomeSystems = [
        "aarch64-linux"
        "x86_64-linux"
      ];

      androidCliSystems = [
        "aarch64-darwin"
        "x86_64-linux"
      ];

      androidCliOverlay = final: prev: {
        android-cli = final.callPackage ./pkgs/android-cli.nix { };
      };

      herdrCoreOverlay = final: prev: {
        herdr-core = final.callPackage ./pkgs/herdr-core.nix { };
      };

      bunVersion = "1.4.0";
      bunOverlay = final: prev: {
        # nixpkgs is still on 1.3.13.
        bun = prev.bun.overrideAttrs (_: {
          version = bunVersion;
          src = final.fetchurl {
            url = "https://github.com/oven-sh/bun/releases/download/bun-v${bunVersion}/bun-darwin-aarch64.zip";
            hash = "sha256-xmnpf2Fk4cluBwF0jbmN+ndJKQjL2DlMdVcTSnNd44E=";
          };
        });
      };

      currentStandaloneHomeSystem =
        if !(builtins ? currentSystem) then
          throw ''
            homeConfigurations.alpine needs host system detection, which requires impure flake evaluation.
            Use one of:
              - home-manager switch --flake .#alpine --impure
              - nix run .#alpine
              - home-manager switch --flake .#alpine-aarch64-linux
              - home-manager switch --flake .#alpine-x86_64-linux
          ''
        else if builtins.elem builtins.currentSystem supportedStandaloneHomeSystems then
          builtins.currentSystem
        else
          throw ''
            Unsupported standalone Home Manager system: ${builtins.currentSystem}
            Supported systems: ${builtins.concatStringsSep ", " supportedStandaloneHomeSystems}
          '';

      mkStandaloneHomeConfiguration = system:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          extraSpecialArgs = { inherit piAgent; };
          modules = [
            ./alpine/home.nix
            {
              nixpkgs.config = {
                allowUnfree = true;
                allowUnfreePredicate = (_: true);
              };
            }
          ];
        };

      mkStandaloneHomeApp = system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          homeManager = home-manager.packages.${system}.default;
          switchScript = pkgs.writeShellApplication {
            name = "alpine-home-manager";
            runtimeInputs = [ homeManager ];
            text = ''
              exec home-manager switch --flake ${self.outPath}#alpine-${system} "$@"
            '';
          };
        in {
          type = "app";
          program = "${switchScript}/bin/alpine-home-manager";
        };

      mkAndroidCliPackages = system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ androidCliOverlay ];
            config = {
              allowUnfree = true;
              allowUnfreePredicate = (_: true);
            };
          };
          package = pkgs.android-cli;
        in {
          default = package;
          android-cli = package;
        };

      configuration = { pkgs, home-manager, nixpkgs, ... }:
       {
         imports = [ inputs.home-manager.darwinModules.home-manager ];
         nixpkgs.config = {
           allowUnfree = true;
           allowUnfreePredicate = (_: true);
         };
         users.users.steven = {
           name = "steven";
           home = "/Users/steven";
           shell = pkgs.fish;
         };
         home-manager.useGlobalPkgs = true;
         home-manager.extraSpecialArgs = { inherit piAgent; };
         home-manager.backupFileExtension = "backup";
         home-manager.users.steven = {
           imports = [
             ./darwin/home.nix
             inputs.nixcord.homeModules.nixcord
           ];
         };

         # List packages installed in system profile. To search by name, run:
         # $ nix-env -qaP | grep wget
         # Keep nix-darwin's activation checker rooted. Determinate Nixd's
         # automatic GC otherwise removes this build-time dependency after
         # each switch, forcing ShellCheck to be downloaded again.
         environment.systemPackages = [ pkgs.shellcheck ];
          environment.systemPath = [
            "/nix/var/nix/profiles/default/bin"
            "/opt/homebrew/bin"
          ];


      # For darwin-nix to work on determinate nix
      nix.enable = false;

      # Necessary for using flakes on this system.
      # nix.settings.experimental-features = "nix-command flakes";
      # nix.optimise.automatic = true;

      # Enable alternative shell support in nix-darwin.
      programs.fish.enable = true;
      # Login shell path that doesn't live under /run. /run/current-system is
      # recreated by the activate-system boot job, which has been failing.
      environment.shells = [ pkgs.fish "/Users/steven/.nix-profile/bin/fish" ];

      # The activate-system boot job discards its stderr. Log it so the next
      # failure can be read.
      launchd.daemons.activate-system.serviceConfig = {
        StandardErrorPath = "/var/log/activate-system.log";
        StandardOutPath = "/var/log/activate-system.log";
      };

      # Home Manager's launchd module wraps agents in a /nix/store shell script
      # (launchd-certificate-environment), which macOS launchd rejects with
      # Operation not permitted. Run AeroSpace directly via nix-darwin using
      # the stable app bundle path (no /bin/sh wrapper) so macOS TCC attributes
      # Accessibility permission to AeroSpace.app rather than /bin/sh or a
      # shifting /nix/store path.
      launchd.user.agents.aerospace = {
        serviceConfig = {
          ProgramArguments = [
            "/Users/steven/Applications/Home Manager Apps/AeroSpace.app/Contents/MacOS/AeroSpace"
          ];
          KeepAlive = {
            SuccessfulExit = false;
          };
          RunAtLoad = true;
          ProcessType = "Interactive";
          LimitLoadToSessionType = "Aqua";
          ThrottleInterval = 10;
          StandardOutPath = "/tmp/aerospace.log";
          StandardErrorPath = "/tmp/aerospace.err.log";
        };
      };

      # Start the detached Rex server on login (with macOS Automatic Login if
      # headless reboot access is needed) so shells inherit the gui/501 session,
      # SSH_AUTH_SOCK, and unlocked Login Keychain (for agy/ssh). Wait for
      # /nix/store first so restored fish sessions find ~/.nix-profile/bin/fish.
      launchd.user.agents.rex-server = {
        serviceConfig = {
          ProgramArguments = [
            "/bin/sh"
            "-c"
            ''/bin/wait4path /nix/store && exec "/Users/steven/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex" server start --tailscale --tailscale-hostname stevens-mac-mini-rex''
          ];
          EnvironmentVariables = {
            PATH = "/run/current-system/sw/bin:/Users/steven/.nix-profile/bin:/nix/var/nix/profiles/default/bin:/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin";
            SHELL = "/Users/steven/.nix-profile/bin/fish";
            REX_APP = "/Applications/Rex.app";
          };
          RunAtLoad = true;
          KeepAlive = false;
          LimitLoadToSessionType = "Aqua";
          StandardOutPath = "/tmp/rex-server.log";
          StandardErrorPath = "/tmp/rex-server.err.log";
        };
      };

      # Set Git commit hash for darwin-version.
      system.configurationRevision = self.rev or self.dirtyRev or null;

      # Used for backwards compatibility, please read the changelog before changing.
      # $ darwin-rebuild changelog
      system.stateVersion = 6;

      # The platform the configuration will be used on.
      nixpkgs.hostPlatform = "aarch64-darwin";

      # Required for launchd user agents (like neru)
      system.primaryUser = "steven";
    };
  in
  {
    # Build darwin flake using:
    # $ darwin-rebuild build --flake .#proputer
    darwinConfigurations."proputer" = nix-darwin.lib.darwinSystem {
      specialArgs = { inherit home-manager homebrew-core homebrew-cask homebrew-smctemp homebrew-egoist homebrew-thermalforge homebrew-nikitabobko; brew-src = inputs.nix-homebrew.inputs.brew-src; };
      modules = [ 
        inputs.nix-homebrew.darwinModules.nix-homebrew
        ./modules/nix-homebrew.nix
        ./modules/mount-realme.nix
        { nixpkgs.overlays = [ androidCliOverlay bunOverlay herdrCoreOverlay ]; }
        neru.darwinModules.default
        { nixpkgs.overlays = [ neru.overlays.default ]; }
        { services.neru.enable = true; }
        configuration 
      ];
    };



    packages = nixpkgs.lib.genAttrs androidCliSystems mkAndroidCliPackages;

    apps = nixpkgs.lib.genAttrs supportedStandaloneHomeSystems (system: {
      alpine = mkStandaloneHomeApp system;
    });

    # Standalone Home Manager for Alpine chroot (Termux)
    homeConfigurations = {
      alpine = mkStandaloneHomeConfiguration currentStandaloneHomeSystem;
      alpine-aarch64 = mkStandaloneHomeConfiguration "aarch64-linux";
      alpine-aarch64-linux = mkStandaloneHomeConfiguration "aarch64-linux";
      alpine-x86_64 = mkStandaloneHomeConfiguration "x86_64-linux";
      alpine-x86_64-linux = mkStandaloneHomeConfiguration "x86_64-linux";
    };
  };
}
