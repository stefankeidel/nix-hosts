{
  config,
  pkgs,
  ...
}: {
  services.nextcloud = {
    enable = true;

    package = pkgs.nextcloud35;
    phpPackage = pkgs.php84;
    hostName = "cloud.keidel.me";
    https = true;
    database.createLocally = true;

    config.dbtype = "mysql";

    extraApps = {
      inherit (config.services.nextcloud.package.packages.apps) cospend;
    };
  };

  services.nginx.virtualHosts.${config.services.nextcloud.hostName} = {
    forceSSL = true;
    enableACME = true;
  };
}
