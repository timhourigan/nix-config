{ pkgs, ... }:

# restic
# https://mynixos.com/nixpkgs/options/services.restic.backups.%3Cname%3E
# https://search.nixos.org/options?channel=24.11&show=services.restic.backups

# timerConfig
# https://www.freedesktop.org/software/systemd/man/latest/systemd.time.html#Calendar%20Events

# Example to list files in latest snapshot
# sudo restic-birdnet-go-db-local --repo /mnt/backup/birdnet-go-db/ ls latest

let
  birdnetGoDir = "/var/lib/birdnet-go";
  # Consistent copy of the live SQLite database, created below
  birdnetGoDbCopy = "${birdnetGoDir}/backup/birdnet.db";
in
{
  services.restic.backups = {
    # Config and database, which change constantly
    birdnet-go-db-local = {
      initialize = true;
      paths = [ birdnetGoDir ];
      exclude = [
        # Live database, backed up from the copy instead
        "${birdnetGoDir}/data/birdnet.db*"
        # Models, downloaded again by the app
        "${birdnetGoDir}/data/models"
      ];
      backupPrepareCommand = ''
        mkdir -p "$(dirname ${birdnetGoDbCopy})"
        rm -f ${birdnetGoDbCopy}
        ${pkgs.sqlite}/bin/sqlite3 ${birdnetGoDir}/data/birdnet.db ".backup ${birdnetGoDbCopy}"
      '';
      repository = "/mnt/backup/birdnet-go-db";
      passwordFile = "/etc/nixos/secrets/restic-birdnet-go-db-local";
      timerConfig = {
        # Every six hours, with a random starting time
        OnCalendar = "*-*-* 00/6:00:00";
        Persistent = true;
        RandomizedDelaySec = "1800";
      };
      pruneOpts = [
        "--keep-hourly 24"
        "--keep-daily 7"
        "--keep-weekly 5"
        "--keep-monthly 12"
        "--keep-yearly 20"
      ];
    };

    # Short history, so the backup stays close to the size of the clips directory
    birdnet-go-clips-local = {
      initialize = true;
      paths = [ "/mnt/data/birdnet-go/clips" ];
      repository = "/mnt/backup/birdnet-go-clips";
      passwordFile = "/etc/nixos/secrets/restic-birdnet-go-clips-local";
      timerConfig = {
        # Daily, with a random starting time
        OnCalendar = "*-*-* 03:00:00";
        Persistent = true;
        RandomizedDelaySec = "1800";
      };
      pruneOpts = [
        "--keep-daily 7"
        "--keep-weekly 4"
      ];
    };
  };

  # Don't back up to the root filesystem if the backup device isn't mounted
  systemd.services.restic-backups-birdnet-go-db-local.unitConfig.RequiresMountsFor = [
    "/mnt/backup"
  ];
  # Don't back up an empty clips directory if the clips device isn't mounted
  systemd.services.restic-backups-birdnet-go-clips-local.unitConfig.RequiresMountsFor = [
    # Source
    "/mnt/data/birdnet-go/clips"
    # Destination
    "/mnt/backup"
  ];
}
