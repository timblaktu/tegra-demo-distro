{
  description = "NVIDIA Tegra Demo Distro Yocto development environment";

  # NOTE: Using mkShell directly instead of buildFHSEnv to avoid host system leakage issues
  # Based on lessons learned from AMD BSP environment setup (Perl 5.40 issues, locale problems)
  # Reference: OE4T tegra-demo-distro for Jetson Orin Nano and other NVIDIA platforms

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.05";
  };

  outputs = { self, nixpkgs }:
    let
      supportedSystems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
    in
    {
      devShells = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};

          # Python environment with Yocto-required packages
          pythonEnv = pkgs.python3.withPackages (ps: with ps; [
            pip
            pexpect
            gitpython
            jinja2
            subunit
            pylint
            # Additional packages for meta-tegra recipes
            pyserial
            pyyaml
            jsonschema
            setuptools
          ]);

          # Use Perl 5.38 to avoid "when is deprecated" errors with 5.40
          perl538 = pkgs.perl538;

          # Yocto build dependencies for tegra-demo-distro
          yoctoDeps = with pkgs; [
            # Core build tools
            gawk
            wget
            git
            git-lfs # Needed for NVIDIA binary assets
            diffstat
            unzip
            texinfo
            gcc
            gnumake
            binutils
            cmake # Required by many meta-tegra recipes

            # Use specific Perl version
            perl538
            perl538Packages.XMLParser

            # Build essentials
            chrpath
            socat
            cpio
            bc # Required for kernel builds

            # RPC tools (required for Yocto HOSTTOOLS)
            rpcsvc-proto
            libtirpc

            # Compression/archive tools
            xz
            zstd
            lz4
            bzip2
            gzip
            pigz # Parallel gzip for faster operations

            # Utilities
            debianutils
            iputils
            file
            patch
            hostname # Required by some recipes
            tree
            rsync # Useful for deployment

            # Development libraries
            ncurses
            ncurses.dev
            zlib
            zlib.dev
            openssl
            openssl.dev
            readline
            readline.dev
            libxml2
            libxml2.dev
            expat
            expat.dev

            # Graphics/SDL dependencies (for qemu and tools)
            SDL2
            SDL2.dev
            libGL
            mesa

            # Terminal emulator
            xterm

            # Locale support (critical for Yocto)
            glibcLocales

            # Package management tools
            rpm
            dpkg # Some recipes may create deb packages

            # Documentation tools
            which
            findutils
            gnutar

            # Session management for long builds
            tmux
            screen

            # Additional tools for NVIDIA/Tegra work
            dtc # Device tree compiler
            ubootTools # For mkimage and fitimage support
            mtdutils # For flash tools
            e2fsprogs # For ext filesystem tools
            dosfstools # For FAT filesystem tools
            mtools # MS-DOS tools
            parted # Partition management
            util-linux # Various system utilities

            # Python packages needed by host tools
            python3

            # Network tools
            curl
            openssh

            # For menuconfig
            ncurses
            pkg-config
          ];

        in
        {
          default = pkgs.mkShell {
            name = "tegra-demo-distro-yocto";

            buildInputs = yoctoDeps ++ [ pythonEnv ];

            # CRITICAL: Set locale to avoid Yocto build issues
            LOCALE_ARCHIVE = "${pkgs.glibcLocales}/lib/locale/locale-archive";
            LANG = "en_US.UTF-8";
            LC_ALL = "en_US.UTF-8";

            # Ensure Python can find its packages
            PYTHONPATH = "${pythonEnv}/${pythonEnv.sitePackages}";

            # PATH setup - ensure Perl 5.38 takes precedence
            # This prevents "when is deprecated" errors in libxcrypt/shadow builds
            PATH = "${perl538}/bin:$PATH";

            shellHook = ''
              # Ensure correct Perl version is first in PATH
              export PATH="${perl538}/bin:$PATH"

              # Verify we're using the right Perl
              PERL_VERSION=$(perl -e 'print $^V' | sed 's/v//')
              if [[ "$PERL_VERSION" != "5.38"* ]]; then
                echo "WARNING: Expected Perl 5.38.x but found $PERL_VERSION"
              fi

              echo "╔══════════════════════════════════════════════════════════════════════╗"
              echo "║     NVIDIA Tegra Demo Distro - Yocto Development Environment        ║"
              echo "║     Branch: whinlatter | L4T R36.4.4 | JetPack 6.2.1                ║"
              echo "╚══════════════════════════════════════════════════════════════════════╝"
              echo ""
              echo "Environment Configuration:"
              echo "  • Perl version: $PERL_VERSION (5.38 required for Yocto compatibility)"
              echo "  • Python: $(python3 --version 2>&1 | cut -d' ' -f2)"
              echo "  • GCC: $(gcc --version | head -1 | cut -d' ' -f3)"
              echo "  • Locale: $LANG (UTF-8 required for builds)"
              echo ""
              echo "Available Machines (--machine option for setup-env):"
              echo "  • jetson-orin-nano-devkit        - Orin Nano Dev Kit (SD card)"
              echo "  • jetson-orin-nano-devkit-nvme   - Orin Nano Dev Kit (NVMe boot)"
              echo "  • jetson-orin-nx-xavier-nx-devkit - Orin NX on Xavier NX carrier"
              echo "  • jetson-agx-orin-devkit         - AGX Orin Dev Kit"
              echo "  • jetson-agx-xavier-devkit       - AGX Xavier Dev Kit"
              echo ""
              echo "Quick Start:"
              echo "  1. Initialize submodules (if not done):"
              echo "     git submodule update --init"
              echo ""
              echo "  2. Set up build environment:"
              echo "     . ./setup-env --machine jetson-orin-nano-devkit"
              echo ""
              echo "  3. Build an image:"
              echo "     bitbake demo-image-weston    # Wayland/Weston image"
              echo "     bitbake demo-image-base      # Minimal console image"
              echo "     bitbake demo-image-full      # Full image with CUDA samples"
              echo ""
              echo "Build Tips:"
              echo "  • First build downloads ~40GB (use DL_DIR cache)"
              echo "  • Set BB_NUMBER_THREADS and PARALLEL_MAKE in local.conf"
              echo "  • NVIDIA SDK Manager downloads can be cached with NVIDIA_DEVNET_MIRROR"
              echo "  • Use 'bitbake -k' to continue building despite failures"
              echo ""
              echo "Troubleshooting:"
              echo "  • Locale issues: Add SANITY_TESTED_DISTROS = \"\" to local.conf"
              echo "  • Git LFS: Run 'git lfs pull' if binary files are missing"
              echo "  • CUDA issues: Ensure NVIDIA_DEVNET_MIRROR points to SDK downloads"
              echo ""
              echo "Documentation:"
              echo "  • Meta-tegra wiki: https://github.com/OE4T/meta-tegra/wiki"
              echo "  • Yocto 5.0 docs: https://docs.yoctoproject.org/5.0/"
              echo ""

              # Check if we're in the right directory
              if [ -f "setup-env" ]; then
                # Check submodule status
                if [ ! -d "repos/bitbake/.git" ]; then
                  echo "⚠ WARNING: Git submodules not initialized. Run:"
                  echo "  git submodule update --init"
                  echo ""
                fi

                # Check for existing builds
                if ls build* 2>/dev/null | grep -q .; then
                  echo "Existing build directories found:"
                  for dir in build*/; do
                    [ -d "$dir" ] && echo "  • $dir"
                  done
                  echo ""
                fi
              else
                echo "⚠ Not in tegra-demo-distro root directory"
                echo "  Please cd to the repository root before running setup-env"
                echo ""
              fi

              # Git configuration check
              if [ -z "$(git config --global user.email 2>/dev/null)" ] || [ -z "$(git config --global user.name 2>/dev/null)" ]; then
                echo "NOTE: Git identity not configured. Yocto requires this:"
                echo "  git config --global user.email 'you@example.com'"
                echo "  git config --global user.name 'Your Name'"
                echo ""
              fi

              # Warn about potential sanity check issues
              echo "NOTE: If you encounter locale sanity check failures, add to local.conf:"
              echo "  SANITY_TESTED_DISTROS = \"\""
              echo "  or"
              echo "  INHERIT:remove = \"sanity\""
              echo ""
            '';
          };
        });
    };
}
