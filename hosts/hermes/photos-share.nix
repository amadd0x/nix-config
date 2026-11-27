# Read-only SMB share of the photo archive, for editing on atlas's Windows side:
#   \\hermes\photos  (user amaddox; set its SMB password once: sudo smbpasswd -a amaddox)
#
# Port 445 is open on tailscale0 only, so the laptop never serves it on hotel
# or cafe Wi-Fi. Windows reaches it through the Tailscale client.
{...}: {
  services.samba = {
    enable = true;
    nmbd.enable = false; # no NetBIOS browsing; connect by name or IP
    winbindd.enable = false;
    settings = {
      global = {
        "server min protocol" = "SMB3";
        "map to guest" = "never";
      };
      photos = {
        path = "/home/amaddox/Pictures/Archive";
        "read only" = "yes";
        "valid users" = "amaddox";
      };
    };
  };

  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [445];
}
