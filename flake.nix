{
  description = "Sharing home-manager modules between nixos and darwin";

  # Add all your dependencies here
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs?ref=nixos-unstable";

    blueprint.url = "github:numtide/blueprint";
    blueprint.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # Upstream has not cut a nix-darwin-26.11 branch yet.
    nix-darwin.url = "github:nix-darwin/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    stefan-website = {
      type = "github";
      owner = "stefankeidel";
      repo = "website";
      flake = false;
    };

    agenix.url = "github:ryantm/agenix/b027ee29d959fda4b60b57566d64c98a202e0feb";
    agenix.inputs.nixpkgs.follows = "nixpkgs";
    agenix.inputs.darwin.follows = "nix-darwin";
    agenix.inputs.home-manager.follows = "home-manager";

    comin.url = "github:nlewo/comin";
    comin.inputs.nixpkgs.follows = "nixpkgs";
    comin.inputs.treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";

    llm-agents.url = "github:numtide/llm-agents.nix";
    llm-agents.inputs.nixpkgs.follows = "nixpkgs";

    nix-doom-emacs-unstraightened.url = "github:marienz/nix-doom-emacs-unstraightened";
    nix-doom-emacs-unstraightened.inputs.nixpkgs.follows = "nixpkgs";
    nix-doom-emacs-unstraightened.inputs.emacs-overlay.inputs.nixpkgs.follows = "nixpkgs";
    nix-doom-emacs-unstraightened.inputs.emacs-overlay.inputs.nixpkgs-stable.follows = "nixpkgs";

    # pi coding agent
    pi.url = "github:lukasl-dev/pi.nix";
    pi.inputs.nixpkgs.follows = "nixpkgs";
    pi.inputs.nixpkgs-x86_64-darwin.follows = "nixpkgs";
    pi.inputs.flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";

    pi-memory = {
      url = "github:jayzeng/pi-memory";
      flake = false;
    };

    pi-observational-memory = {
      url = "github:elpapi42/pi-observational-memory";
      flake = false;
    };

    pi-web-access = {
      url = "github:nicobailon/pi-web-access";
      flake = false;
    };

    pi-schedule-prompt = {
      url = "github:tintinweb/pi-schedule-prompt";
      flake = false;
    };

    pi-provider-litellm = {
      url = "github:balcsida/pi-provider-litellm";
      flake = false;
    };

    pi-gitlab = {
      url = "github:stefankeidel/pi-gitlab";
      flake = false;
    };

    pi-confluence = {
      url = "github:stefankeidel/pi-confluence";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  # Load the blueprint
  outputs = inputs: inputs.blueprint { inherit inputs; };

  nixConfig = {
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://pi.cachix.org"
      "https://cache.numtide.com"
      "https://doom-emacs-unstraightened.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "pi.cachix.org-1:lGeoGJaZ5ZDabuRzkcD5EBTNnDM4HJ1vqeOxlWk1Flk="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "doom-emacs-unstraightened.cachix.org-1:O5oOlRPnmQEvVaFyuMTmthCEooHbrg54WgSLR07tmg4="
    ];
  };
}
