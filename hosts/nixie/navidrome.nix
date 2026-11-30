{ lib, ... }:
{
  age.secrets.navidrome-env = {
    file = ../../secrets/navidrome.env.age;
    owner = "navidrome";
    group = "navidrome";
    mode = "600";
    path = "/var/lib/navidrome/navidrome.env";
  };

  services.navidrome = {
    enable = true;
    openFirewall = true;

    environmentFile = "/var/lib/navidrome/navidrome.env";

    settings = {
      Address = "0.0.0.0";
      Port = 4533;
      MusicFolder = "/mnt/sb/music";
      LogLevel = "INFO";
      Scanner.Schedule = "@every 1h";
    };
  };

  # The storage box owns this directory. Do not create it on the bare mountpoint.
  systemd.tmpfiles.settings.navidromeDirs."/mnt/sb/music" = lib.mkForce { };

  systemd.services.navidrome = {
    # Stop/restart Navidrome together with the rclone mount. The assertion
    # prevents a start without the mount, while BindPaths pins the mounted
    # filesystem in Navidrome's namespace instead of ever exposing the bare
    # local directory.
    bindsTo = [ "rclone-mount-sb.service" ];
    partOf = [ "rclone-mount-sb.service" ];
    after = [ "rclone-mount-sb.service" ];
    unitConfig.AssertPathIsMountPoint = "/mnt/sb";
    serviceConfig = {
      BindPaths = [ "/mnt/sb" ];
      # Do not let a stuck scanner retain the FUSE mount indefinitely.
      # systemd escalates to SIGKILL after this timeout and waits for the
      # complete service cgroup to disappear before considering it stopped.
      KillMode = "control-group";
      SendSIGKILL = true;
      TimeoutStopSec = "15s";
    };
  };
}
