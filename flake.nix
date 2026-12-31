{
  description = "Castkeeper: set up and control a Chromecast without Google Home";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        config.android_sdk.accept_license = true;
      };
      jdk = pkgs.jdk17;
    in
    {
      devShells.${system} = {
        # Used inside a kraal env: kraal.nix supplies the Android SDK and the
        # aapt2 override, so this must not set ANDROID_HOME or GRADLE_OPTS.
        default = pkgs.mkShell {
          packages = [ jdk ];
          JAVA_HOME = jdk.home;
        };

        # For a NixOS machine without kraal: `nix develop .#android`.
        # Keep the versions in step with kraal.nix.
        android =
          let
            buildTools = "36.0.0";
            android = pkgs.androidenv.composeAndroidPackages {
              platformVersions = [ "36" ];
              buildToolsVersions = [ buildTools ];
              includeEmulator = false;
              includeSystemImages = false;
              includeNDK = false;
              includeSources = false;
              includeCmake = false;
            };
            sdk = "${android.androidsdk}/libexec/android-sdk";
          in
          pkgs.mkShell {
            packages = [
              jdk
              android.androidsdk
            ];
            JAVA_HOME = jdk.home;
            ANDROID_HOME = sdk;
            # Google's prebuilt aapt2 can't run on NixOS.
            GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${sdk}/build-tools/${buildTools}/aapt2";
          };
      };
    };
}
