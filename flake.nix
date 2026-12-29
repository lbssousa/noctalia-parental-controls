{
  description = "Family schedule and optional session monitor for Noctalia";
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  outputs = { self, nixpkgs, ... }:
    let
      forSystems = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ];
    in {
      nixosModules.default = import ./module.nix { inherit self; };
      packages = forSystems (system:
        let pkgs = nixpkgs.legacyPackages.${system};
        in {
          vm-test = import ./tests/vm.nix { inherit pkgs self; };
          default = pkgs.stdenvNoCC.mkDerivation {
            pname = "noctalia-parental-controls";
            version = (builtins.fromTOML (builtins.readFile ./plugin/plugin.toml)).version;
            src = ./.;
            nativeCheckInputs = [ pkgs.lua pkgs.python3 ];
            doCheck = true;
            checkPhase = ''
              lua tests/test.lua
              python3 -B -m unittest discover -s tests
            '';
            installPhase = ''
              dest="$out/share/noctalia/plugins/parental-controls"
              mkdir -p "$dest"
              cp -r plugin/. "$dest/"
              install -Dm644 LICENSE "$out/share/licenses/noctalia-parental-controls/LICENSE"
              install -Dm644 backend/monitor.py "$out/lib/noctalia-parental-controls/monitor.py"
              substituteInPlace "$out/lib/noctalia-parental-controls/monitor.py" \
                --replace-fail /usr/bin/loginctl ${pkgs.systemd}/bin/loginctl
              unit="$out/lib/systemd/system/noctalia-parental-controls.service"
              install -Dm644 backend/noctalia-parental-controls.service "$unit"
              substituteInPlace "$unit" \
                --replace-fail /usr/bin/python3 ${pkgs.python3}/bin/python3 \
                --replace-fail /usr/lib/noctalia-parental-controls "$out/lib/noctalia-parental-controls"
              substituteInPlace "$dest/service.luau" \
                --replace-fail '"id"' '"${pkgs.coreutils}/bin/id"'
            '';
            meta.license = pkgs.lib.licenses.mit;
          };
        });
      checks = forSystems (system: {
        plugin = self.packages.${system}.default;
      });
    };
}
