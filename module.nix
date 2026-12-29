{ self }:
{ config, lib, pkgs, ... }:
let
  package = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
  cfg = config.services.noctalia-parental-controls;
  inherit (lib) mkOption types;
  time = types.strMatching "([01][0-9]|2[0-3]):[0-5][0-9]";
  window = types.submodule {
    options = {
      start = mkOption { type = time; };
      end = mkOption { type = types.either time (types.enum [ "24:00" ]); };
    };
  };
  policy = types.submodule {
    options = {
      enforce = mkOption { type = types.bool; default = false; };
      dailyMinutes = mkOption {
        type = types.nullOr (types.ints.between 1 1440);
        default = null;
      };
      supervised = mkOption { type = types.bool; };
      schedule = mkOption {
        type = types.attrsOf window;
        default = {};
      };
    };
  };
  valid = uid: p:
    builtins.match "(0|[1-9][0-9]{0,9})" uid != null
    && (!p.enforce || (cfg.service.enable && p.supervised && builtins.fromJSON uid >= 1000
        && builtins.fromJSON uid < 4294967295 && uid != "65534"))
    && (p.dailyMinutes == null || p.enforce)
    && (p.supervised || p.schedule == {})
    && lib.all (day:
      builtins.elem day [ "mon" "tue" "wed" "thu" "fri" "sat" "sun" ]
      && p.schedule.${day}.start < p.schedule.${day}.end
    ) (builtins.attrNames p.schedule);
in {
  options.services.noctalia-parental-controls = {
    enable = lib.mkEnableOption "Noctalia's family schedule";
    service.enable = lib.mkEnableOption "the logind parental schedule monitor";
    policies = mkOption {
      type = types.attrsOf policy;
      default = {};
      description = "Public weekly schedules indexed by numeric UID. Omitted days have no window.";
    };
  };
  config = lib.mkIf cfg.enable {
    environment.pathsToLink = [ "/share/noctalia/plugins" ];
    environment.systemPackages = [ package ];
    systemd.packages = lib.mkIf cfg.service.enable [ package ];
    systemd.services.noctalia-parental-controls = lib.mkIf cfg.service.enable {
      wantedBy = [ "multi-user.target" ];
    };
    assertions = lib.mapAttrsToList (uid: p: {
      assertion = valid uid p;
      message = "Invalid Noctalia schedule for UID ${uid}. Use mon–sun and increasing HH:MM times.";
    }) cfg.policies;
    environment.etc = lib.mapAttrs' (uid: p:
      lib.nameValuePair "noctalia-parental-controls/${uid}.json" {
        text = builtins.toJSON ({
          version = 1;
          inherit (p) supervised;
        } // lib.optionalAttrs p.supervised { inherit (p) schedule; }
          // lib.optionalAttrs p.enforce { enforce = true; }
          // lib.optionalAttrs (p.dailyMinutes != null) { inherit (p) dailyMinutes; });
      }
    ) cfg.policies;
  };
}
