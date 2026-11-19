# Discord, plus workarounds for two bugs in it on NixOS.
{pkgs, ...}: let
  # Incoming H.264 video fails with "Failed to start camera, Error: 2012".
  # Discord's own hardware decoder fails on this NVIDIA setup, so it falls back
  # to Cisco's OpenH264. Discord 1.0.158/1.0.159 then looks for
  # libopenh264-2.5.1-linux64.7.so but downloads 2.7.0. It tries to load the
  # library only once per launch, and its startup cleanup deletes any file it
  # didn't download.
  #
  # Fix: replace Discord's OpenH264 cache folder with a read-only folder in the
  # Nix store. It holds Cisco's 2.7.0 build (byte-identical to Discord's
  # download) and links the 2.5.1 name to it. The cleanup can't delete anything
  # there.
  #
  # Remove this once Discord stops asking for 2.5.1. Check for
  # "Setting OpenH264 library path" in ~/.config/discord/logs/discord-webrtc_0.
  openh264Version = "2.7.0-linux64.8";
  openh264 = pkgs.fetchurl {
    url = "http://ciscobinary.openh264.org/libopenh264-${openh264Version}.so.bz2";
    hash = "sha256-RK0N0sWvK6yE0m+J8utOJocIuHOTI9FdM4N/ciHOSYA=";
  };
  openh264Cache = pkgs.runCommand "discord-openh264-cache" {nativeBuildInputs = [pkgs.bzip2];} ''
    mkdir $out
    bunzip2 -c ${openh264} > $out/libopenh264-${openh264Version}.so
    ln -s libopenh264-${openh264Version}.so $out/libopenh264-2.5.1-linux64.7.so
  '';
  cacheDir = "/home/amaddox/.config/discord/discord_asset_cache";
in {
  environment.systemPackages = [
    # Unstable's Discord runs in an FHS env (useFHSEnv), leaving the binary
    # unmodified so Krisp's signature check passes. The 26.05 package modifies
    # the binary and Krisp refuses to load ("not signed by Discord").
    pkgs.unstable.discord
  ];

  systemd.tmpfiles.rules = [
    # Parent folders owned by the user, so tmpfiles doesn't create them as root.
    "d /home/amaddox/.config/discord 0755 amaddox users -"
    "d ${cacheDir} 0755 amaddox users -"
    "L+ ${cacheDir}/openh264 - - - - ${openh264Cache}"
  ];
}
