{ pkgs, self }:
pkgs.testers.runNixOSTest {
  name = "noctalia-parental-controls";
  enableOCR = true;
  nodes.machine = {
    imports = [ self.nixosModules.default ];
    users.users.alice = {
      uid = 1000;
      isNormalUser = true;
    };
    services.getty.autologinUser = "alice";
    services.noctalia-parental-controls = {
      enable = true;
      service.enable = true;
      policies."1000" = {
        supervised = true;
        schedule.mon = {
          start = "08:00";
          end = "20:00";
        };
      };
    };
    environment.systemPackages = [ pkgs.noctalia ];
    programs.sway.enable = true;
    virtualisation.memorySize = 3072;
    virtualisation.qemu.options = [ "-vga none -device virtio-gpu-pci" ];
    environment.variables = {
      WLR_RENDERER = "pixman";
      LIBGL_ALWAYS_SOFTWARE = "1";
    };
    programs.bash.loginShellInit = ''
      if [ "$(tty)" = /dev/tty1 ]; then
        mkdir -p ~/.config/{sway,noctalia}
        sed 's|@PLUGINS@|/run/current-system/sw/share/noctalia/plugins|' \
          ${./desktop.toml} > ~/.config/noctalia/config.toml
        echo 'exec systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP && systemd-run --user --unit=test-shell /run/current-system/sw/bin/noctalia' > ~/.config/sway/config
        exec sway
      fi
    '';
  };
  testScript = ''
    machine.wait_for_unit("multi-user.target")
    machine.wait_for_unit("noctalia-parental-controls.service")
    machine.succeed("noctalia plugins lint /run/current-system/sw/share/noctalia/plugins/parental-controls")
    ipc = "systemd-run --user --machine=alice@.host --wait --pipe --quiet /run/current-system/sw/bin/noctalia msg "
    machine.wait_until_succeeds(ipc + "theme-mode-get", timeout=180)
    machine.succeed(ipc + "panel-toggle lbssousa/parental-controls:panel")
    machine.wait_for_text("Monday", timeout=90)
    machine.screenshot("schedule")
    monitor_pid = "systemctl show --value -p MainPID noctalia-parental-controls.service"
    pid = machine.succeed(monitor_pid).strip()
    assert int(pid) > 0
    machine.succeed("systemctl --user --machine=alice@.host restart test-shell.service")
    machine.wait_until_succeeds(ipc + "theme-mode-get", timeout=180)
    machine.succeed(ipc + "panel-toggle lbssousa/parental-controls:panel")
    machine.wait_for_text("Monday", timeout=90)
    assert machine.succeed(monitor_pid).strip() == pid
    machine.screenshot("schedule-restarted")
  '';
}
