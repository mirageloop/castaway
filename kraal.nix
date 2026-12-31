# kraal.nix: the env for this checkout (kraal's docs/CONFIG.md).
#
# The project's flake devShell (flutter, just, mpv, ...) plus the Android
# SDK from kraal, built once on the kraal host and shared by every env that
# asks for these versions (the flake's android shell would build its own
# copy on each env's disk). They match nix/android-shell.nix: bump them
# together. Emulators run on the host as kraal devices, not with `just emu`.
{ pkgs, ... }:
{
  devShell = "default";
  resources = { cpus = 6; memory = "16G"; disk = "60G"; };
#  network.allow = [ "pub.dev" "storage.googleapis.com" ];
  packages = [ pkgs.jdk17 ];

  android = {
    sdk = {
      platforms = [ "35" "36" ];
      buildTools = [ "36.0.0" ];
      ndk = [ "28.2.13676358" ];
      cmake = [ "3.22.1" ];
    };
    devices = {
      phone = { };
    };
    autostart = [ "phone" ];
  };
  network.presets = [ "android" ];

  nixos = {
    environment.variables.JAVA_HOME = pkgs.jdk17.home;
    # The android shell's aapt2 override, on kraal's SDK: Gradle's aapt2
    # from Maven is a generic Linux binary NixOS can't run.
    environment.extraInit = ''
      export GRADLE_OPTS="-Dorg.gradle.project.android.aapt2FromMavenOverride=$ANDROID_HOME/build-tools/36.0.0/aapt2"
    '';
  };
}
