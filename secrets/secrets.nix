let
  stefan-old-rsa = "ssh-rsa AAAAB3NzaC1yc2EAAAABIwAAAQEAwU52M/vXuUkthu481OGKYMzFGwc9GfjvVwDLt7yQGeDXUZHx5tpL2NEKSS3imnTfOJp25wFTOAJdF63eznIOUEc+5dCZe8xeZ7IMASGlNQJy51sNUlx986BIjYxLbCl0tykkySs82ZNaog9BapjxiHm2tXb1LFR2CsGOg9mLqRVNxQkOj8KkX5+r/NhVxQRFFW8OJn7rgqsyJtA7vKRwEP+nUsokO3cr/+sWeW7APgrnnkh9iYr/ZG6ibZH/m1+t4yW1kcENVy2X8Gyrs0GWMYQCLrBB+zJYBdwxBdeWSt76QlZnOpdwWcaZEC5PUVzTiKtyUok2NjBoqdpnLezrDw==";
  stefan = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE+k2Y/jt225MXR8Sg9oTwVmyckqKyIYnE6S36EP/gsO";
  users = [ stefan stefan-old-rsa ];

  lichtblick-mac = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE8aITOuJ7Z9EzI3KV1Opcy5fJldlCQ+5dzHx1QrLj5c";
  nixie = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE5v6RSePxjUpyDxV6LpU63AcI7YHSjP5jVM+DMed+/7";
  mini = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEpbyIeJsFejzHM4/r1QDYKjFg52bh/J/HZwE/wWsyCZ";
  vault = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICmSHitiberVrKGoVWpMv4xXEQGq3/ZDKExhqNeEQ+SX";
  vault-mini = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGISkJWL4EgTVKwV5CBryYvGPEWQJ7EiHn77m+wqoFFV";
  systems = [
    lichtblick-mac
    nixie
    mini
    vault
    vault-mini
  ];
in
{
  "rclone.conf.age".publicKeys = users ++ systems;
  "restic.age".publicKeys = users ++ systems;
  "pgpass.age".publicKeys = users ++ systems;
  "authinfo.age".publicKeys = users ++ systems;
  "tailscale-authkey.age".publicKeys = users ++ systems;
  "zsh-extra.age".publicKeys = users ++ systems;
  "navidrome.env.age".publicKeys = users ++ systems;
  "nu-extra-env.age".publicKeys = users ++ systems;
  "authelia-jwt-secret.age".publicKeys = users ++ systems;
  "authelia-oidc-hmac-secret.age".publicKeys = users ++ systems;
  "authelia-oidc-issuer-private-key.age".publicKeys = users ++ systems;
  "authelia-storage-encryption-key.age".publicKeys = users ++ systems;
  "immich-oidc-client-secret.age".publicKeys = users ++ systems;
  "immich-oidc-client-secret-digest.age".publicKeys = users ++ systems;
  "authelia-litellm-oidc-client-digest.age".publicKeys = users ++ systems;
  "litellm-oidc-client.env.age".publicKeys = users ++ systems;
  "librechat.env.age".publicKeys = users ++ systems;
  "librechat-meilisearch-key.age".publicKeys = users ++ systems;
  "authelia-librechat-oidc-client-digest.age".publicKeys = users ++ systems;
  "lldap-admin-password.age".publicKeys = users ++ systems;
  "lldap-jwt-secret.age".publicKeys = users ++ systems;
  "gitlab-token.age".publicKeys = users ++ systems;
  "atlassian-token.age".publicKeys = users ++ systems;
  "wanderer-proxy.env.age".publicKeys = users ++ [ nixie ];
 }
