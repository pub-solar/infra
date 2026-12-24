{
  config,
  flake,
  ...
}:
{
  age.secrets.tankstelle-forgejo-actions-runner-token = {
    file = "${flake.self}/secrets/tankstelle-forgejo-actions-runner-token.age";
    mode = "440";
  };
  age.secrets.tankstellezwei-forgejo-actions-runner-token = {
    file = "${flake.self}/secrets/tankstellezwei-forgejo-actions-runner-token.age";
    mode = "440";
  };

  # forgejo actions runner
  # https://forgejo.org/docs/latest/admin/actions/
  # https://docs.gitea.com/usage/actions/quickstart
  services.forgejo-runner.instances = {
    tankstelle = {
      enable = true;
      url = "https://git.pub.solar";
      secrets.server.connections.default.token_url = config.age.secrets.tankstelle-forgejo-actions-runner-token.path;
      settings.server.connections.default.uuid = "";
      labels = [
        "self-hosted:host"
      ];
    };
    tankstellezwei = {
      enable = true;
      url = "https://git.pub.solar";
      secrets.server.connections.default.token_url = config.age.secrets.tankstellezwei-forgejo-actions-runner-token.path;
      settings.server.connections.default.uuid = "";
      labels = [
        "self-hosted:host"
      ];
    };
  };
}
