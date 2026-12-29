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
        echo 'output * scale 2
        bindsym F8 exec noctalia msg panel-toggle lbssousa/parental-controls:panel
        exec systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP SWAYSOCK && systemd-run --user --unit=test-shell /run/current-system/sw/bin/noctalia' > ~/.config/sway/config
        exec sway
      fi
    '';
  };
  testScript = ''
    import json
    import os
    import re
    import subprocess
    import time

    os.environ["OMP_THREAD_LIMIT"] = "1"

    def read_panel(name: str) -> str:
        machine.screenshot(name)
        # The centered 360 x 350 panel below the bar at 2x on 1280 x 800.
        frame = subprocess.check_output(["pngtopam", machine.out_dir / (name + ".png")])
        region = subprocess.check_output(["pamcut", "290", "78", "700", "710"], input=frame)
        inverted = subprocess.check_output(["pnminvert"], input=region)
        text = subprocess.check_output(
            ["tesseract", "stdin", "stdout", "--psm", "6"], input=inverted
        ).decode()
        return " ".join(re.findall(r"\w+", text))

    def press(key: str, name: str, *expected: str) -> None:
        machine.send_key(key)
        for _ in range(15):
            time.sleep(1)
            text = read_panel(name)
            if all(item in text for item in expected):
                print(name, text)
                return
        raise AssertionError((name, expected, text))

    machine.wait_for_unit("multi-user.target")
    machine.wait_for_unit("noctalia-parental-controls.service")
    machine.succeed("noctalia plugins lint /run/current-system/sw/share/noctalia/plugins/parental-controls")
    run = "systemd-run --user --machine=alice@.host --wait --pipe --quiet /run/current-system/sw/bin/"
    ipc = run + "noctalia msg "
    monitor_pid = "systemctl show --value -p MainPID noctalia-parental-controls.service"
    pid = machine.succeed(monitor_pid).strip()
    assert int(pid) > 0
    for lang in ["en", "pt"]:
        if lang == "pt":
            machine.succeed("systemctl --user --machine=alice@.host set-environment LANG=pt_BR.UTF-8 LC_ALL=pt_BR.UTF-8 LANGUAGE=pt_BR")
            machine.succeed("systemctl --user --machine=alice@.host restart test-shell.service")
            week = ("Segunda", "Domingo", "agenda")
            warnings = ("informativa", "Coleta local de dados", "atividades", "tempo de tela")
            notices, schedule, refresh = "Avisos", "Agenda", "Atualizar"
        else:
            week = ("Monday", "Sunday", "schedule")
            warnings = ("informational", "Local data collection", "activity history", "screen time")
            notices, schedule, refresh = "Notices", "Schedule", "Refresh"

        machine.wait_until_succeeds(ipc + "theme-mode-get", timeout=180)
        outputs = json.loads(machine.succeed(run + "swaymsg -r -t get_outputs"))
        assert len(outputs) == 1 and outputs[0]["scale"] == 2
        press("f8", lang + "-schedule", *week, "08 00", "20 00", "Enter " + notices)
        press("ret", lang + "-notices", *warnings, "Enter " + schedule)
        press("tab", lang + "-focus", *warnings, "Enter " + refresh)
        press("ret", lang + "-refreshed", *week, "Enter " + refresh)
        machine.send_key("esc")
        time.sleep(2)
        closed = read_panel(lang + "-closed")
        assert week[0] not in closed and refresh not in closed
        # Reopening also rules out an empty screenshot caused by a crashed shell.
        press("f8", lang + "-reopened", *week, "Enter " + notices)
        assert machine.succeed(monitor_pid).strip() == pid
  '';
}
