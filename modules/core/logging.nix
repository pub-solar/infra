{
  config,
  pkgs,
  lib,
  flake,
  ...
}:
{
  services.journald.settings.Journal = {
    MaxRetentionSec = "3day";
	};
}
