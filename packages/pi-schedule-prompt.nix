{ pkgs, inputs }:

pkgs.buildNpmPackage {
  pname = "pi-schedule-prompt";
  version = (builtins.fromJSON (builtins.readFile "${inputs.pi-schedule-prompt}/package.json")).version;
  src = inputs.pi-schedule-prompt;
  npmDepsHash = "sha256-LmsDm6pLsTa3vFZofSDCgHzuzLMcYmlzIAKD5tMKj2w=";

  dontNpmBuild = true;
  npmInstallFlags = [ "--omit=dev" "--legacy-peer-deps" ];
  npmFlags = [ "--ignore-scripts" ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r src package.json node_modules $out/
    runHook postInstall
  '';
}
