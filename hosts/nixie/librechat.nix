{ config, lib, pkgs, ... }:
let
  # LibreChat requires a nonempty fallback list. A successful /v1/models
  # response replaces it; these are not an allowlist for the fetched models.
  fallbackModels = [
    "chatgpt/gpt-6-luna"
    "github_copilot/claude-sonnet-4.6"
  ];
in
{
  age.secrets = {
    librechat-env.file = ../../secrets/librechat.env.age;
    librechat-meilisearch-key.file = ../../secrets/librechat-meilisearch-key.age;
    authelia-librechat-oidc-client-digest = {
      file = ../../secrets/authelia-librechat-oidc-client-digest.age;
      owner = "authelia-main";
      group = "authelia-main";
      mode = "600";
    };
  };

  # MongoDB uses the SSPL. Do not enable unfree packages globally.
  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "mongodb-ce";

  services.librechat = {
    enable = true;
    enableLocalDB = true;
    meilisearch.enable = true;
    credentialsFile = config.age.secrets.librechat-env.path;
    env = {
      HOST = "127.0.0.1";
      PORT = 3080;
      DOMAIN_CLIENT = "https://ai.keidel.me";
      DOMAIN_SERVER = "https://ai.keidel.me";
      TRUST_PROXY = 1;
      MONGO_URI = lib.mkForce "mongodb://127.0.0.1:27017/librechat";
      ENDPOINTS = "custom";
      ALLOW_EMAIL_LOGIN = false;
      ALLOW_REGISTRATION = false;
      ALLOW_SOCIAL_LOGIN = true;
      ALLOW_SOCIAL_REGISTRATION = true;
      ALLOW_PASSWORD_RESET = false;
      ALLOW_SHARED_LINKS = false;
      ALLOW_SHARED_LINKS_PUBLIC = false;
      OPENID_CLIENT_ID = "librechat";
      OPENID_ISSUER = "https://auth.keidel.me";
      OPENID_SCOPE = "openid profile email";
      OPENID_CALLBACK_URL = "/oauth/openid/callback";
      OPENID_BUTTON_LABEL = "Authelia";
      OPENID_USE_PKCE = true;
      OPENID_GENERATE_NONCE = true;
      OPENID_DISCOVERY_RETRY_ATTEMPTS = 12;
      OPENID_DISCOVERY_RETRY_DELAY_MS = 5000;
    };
    settings = {
      version = "1.3.17";
      cache = true;
      registration = {
        socialLogins = [ "openid" ];
        allowedDomains = [ "keidel.me" ];
      };
      endpoints.custom = [
        {
          name = "LiteLLM";
          apiKey = "\${LITELLM_API_KEY}";
          baseURL = "http://127.0.0.1:4000/v1";
          models = {
            default = fallbackModels;
            fetch = true;
          };
          titleConvo = true;
          titleModel = "current_model";
          modelDisplayLabel = "LiteLLM";
        }
      ];
    };
  };

  services.mongodb = {
    # Use upstream's packaged binary rather than compiling MongoDB from source.
    package = pkgs.mongodb-ce;
    bind_ip = "127.0.0.1";
  };
  services.meilisearch = {
    listenAddress = "127.0.0.1";
    masterKeyFile = config.age.secrets.librechat-meilisearch-key.path;
    settings = {
      env = "production";
      no_analytics = true;
      max_indexing_memory = "256 MiB";
      max_indexing_threads = 1;
    };
  };

  systemd.services.librechat = {
    requires = [ "mongodb.service" "meilisearch.service" ];
    wants = [ "authelia-main.service" "nginx.service" "podman-litellm.service" ];
    after = [ "mongodb.service" "meilisearch.service" "authelia-main.service" "nginx.service" "podman-litellm.service" ];
    # The runtime path is stable; restart when the encrypted contents change.
    restartTriggers = [ config.age.secrets.librechat-env.file ];
  };

  services.authelia.instances.main.settings.identity_providers.oidc.clients = [
    {
      client_id = "librechat";
      client_name = "LibreChat";
      client_secret = ''{{ secret "${config.age.secrets.authelia-librechat-oidc-client-digest.path}" }}'';
      public = false;
      authorization_policy = "two_factor";
      consent_mode = "implicit";
      redirect_uris = [ "https://ai.keidel.me/oauth/openid/callback" ];
      scopes = [ "openid" "profile" "email" ];
      grant_types = [ "authorization_code" ];
      response_types = [ "code" ];
      require_pkce = true;
      pkce_challenge_method = "S256";
      # LibreChat selects client_secret_post when generating the OIDC nonce.
      token_endpoint_auth_method = "client_secret_post";
    }
  ];

  services.nginx.virtualHosts."ai.keidel.me" = {
    forceSSL = true;
    enableACME = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:3080";
      proxyWebsockets = true;
      extraConfig = ''
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $remote_addr;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Forwarded-Host $host;
        client_max_body_size 100m;
        proxy_buffering off;
        proxy_cache off;
        proxy_read_timeout 600s;
        proxy_send_timeout 600s;
      '';
    };
  };
}
