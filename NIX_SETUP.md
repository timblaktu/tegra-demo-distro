# Nix Development Environment for Tegra Demo Distro

This repository includes a Nix flake configuration that provides a reproducible development environment for building Yocto images targeting NVIDIA Jetson platforms.

## Quick Start

### Prerequisites

1. Install Nix with flakes enabled:
```bash
# Install Nix (if not already installed)
sh <(curl -L https://nixos.org/nix/install) --daemon

# Enable flakes
echo "experimental-features = nix-command flakes" >> ~/.config/nix/nix.conf
```

2. Install direnv (optional but recommended):
```bash
nix profile install nixpkgs#direnv
echo 'eval "$(direnv hook bash)"' >> ~/.bashrc  # or ~/.zshrc for zsh
```

### Usage

#### Method 1: Using `nix develop`

```bash
# Clone the repository
git clone https://github.com/OE4T/tegra-demo-distro.git
cd tegra-demo-distro

# Enter the Nix development shell
nix develop

# Initialize submodules
git submodule update --init

# Set up Yocto build environment
. ./setup-env --machine jetson-orin-nano-devkit

# Build an image
bitbake demo-image-weston
```

#### Method 2: Using direnv (automatic environment activation)

```bash
# Clone the repository
git clone https://github.com/OE4T/tegra-demo-distro.git
cd tegra-demo-distro

# Allow direnv to load the environment
direnv allow

# The environment is now automatically loaded
# Continue with submodule init and build steps as above
```

## What's Included

The Nix environment provides:

- **Correct tool versions**: Perl 5.38 (avoiding 5.40 compatibility issues), Python 3.x with Yocto packages
- **All build dependencies**: GCC, make, cmake, git, and ~50+ other required packages
- **Tegra-specific tools**: Device tree compiler, U-Boot tools, MTD utilities
- **Locale configuration**: Proper UTF-8 locale setup to prevent build issues
- **Development tools**: tmux/screen for long builds, git-lfs for binary assets

## Configuration

### Yocto Cache Directories

To speed up builds and share downloads between projects, set these in your shell or `.envrc`:

```bash
export DL_DIR="${HOME}/yocto-cache/downloads"
export SSTATE_DIR="${HOME}/yocto-cache/sstate"
```

### NVIDIA SDK Manager Downloads

If you've downloaded NVIDIA SDK components separately:

```bash
export NVIDIA_DEVNET_MIRROR="file://${HOME}/Downloads/nvidia/sdkm_downloads"
```

### Build Parallelism

Adjust based on your system's CPU cores:

```bash
export BB_NUMBER_THREADS="16"
export PARALLEL_MAKE="-j 16"
```

## Troubleshooting

### Locale Sanity Check Failures

If you encounter locale-related sanity check failures, add to your `build/conf/local.conf`:

```bash
SANITY_TESTED_DISTROS = ""
# or
INHERIT:remove = "sanity"
```

### Perl Version Issues

The environment specifically uses Perl 5.38 to avoid "when is deprecated" errors that occur with Perl 5.40. The flake ensures the correct version is in PATH.

### Missing Submodules

Always initialize submodules after cloning:

```bash
git submodule update --init
```

### Git LFS Files

Some NVIDIA binary files may use Git LFS:

```bash
git lfs pull
```

## Why Nix?

Using Nix provides several advantages:

1. **Reproducible builds**: Everyone gets the exact same tool versions
2. **No system pollution**: Build tools are isolated from your system
3. **Cross-platform**: Works on any Linux distribution (and macOS for cross-compilation)
4. **Version pinning**: Avoid issues from distro package updates
5. **Easy onboarding**: New developers just need Nix and can start building

## Differences from FHS Approach

This flake uses `mkShell` instead of `buildFHSEnv` to avoid issues encountered in other projects:
- Prevents host system tool leakage (e.g., wrong Perl version)
- Better control over PATH and environment variables
- More predictable behavior across different host systems

## Contributing

When modifying build dependencies:

1. Edit `flake.nix` to add/remove packages
2. Test the environment with `nix develop`
3. Update this documentation if needed
4. Commit both `flake.nix` and `flake.lock`

## Additional Resources

- [Meta-tegra Wiki](https://github.com/OE4T/meta-tegra/wiki)
- [Yocto Project Documentation](https://docs.yoctoproject.org/5.0/)
- [Nix Documentation](https://nixos.org/manual/nix/stable/)
- [OE4T Discussions](https://github.com/OE4T/meta-tegra/discussions)