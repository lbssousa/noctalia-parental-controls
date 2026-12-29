"""Weekly schedules and optional daily quota. Only systemd-logind locks sessions."""
import datetime as dt
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import time

DAYS = ("mon", "tue", "wed", "thu", "fri", "sat", "sun")
CLOCK = re.compile(r"(?:[01][0-9]|2[0-3]):[0-5][0-9]")
NAME = "noctalia-parental-controls"
INTERVAL = 5
LOGINCTL = "/usr/bin/loginctl"


def load(path):
    with path.open("rb") as file:
        data = file.read(16385)
    if len(data) > 16384:
        raise ValueError
    result = json.loads(data.decode("utf-8"))
    if type(result) is not dict:
        raise ValueError
    return result


def save(path, data, owner=None):
    """Write privately and replace atomically in a directory managed by systemd."""
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
        name = tmp.name
        try:
            tmp.write(json.dumps(data).encode())
            tmp.flush()
            if owner is not None:
                os.fchmod(tmp.fileno(), 0o400)
                os.fchown(tmp.fileno(), owner, -1)
            os.replace(name, path)
        finally:
            Path(name).unlink(missing_ok=True)


def validate(policy):
    if set(policy) - {"version", "supervised", "schedule", "dailyMinutes", "enforce"}:
        raise ValueError
    if policy.get("version") != 1 or type(policy["version"]) is not int:
        raise ValueError
    if policy.get("supervised") is not True or policy.get("enforce") is not True:
        raise ValueError
    if "dailyMinutes" in policy:
        minutes = policy["dailyMinutes"]
        if type(minutes) is not int or not 1 <= minutes <= 1440:
            raise ValueError
    if type(policy.get("schedule")) is not dict:
        raise ValueError
    for day, window in policy["schedule"].items():
        if day not in DAYS or type(window) is not dict or set(window) != {"start", "end"}:
            raise ValueError
        start, end = window["start"], window["end"]
        if not isinstance(start, str) or not isinstance(end, str):
            raise ValueError
        if not CLOCK.fullmatch(start) or not (end == "24:00" or CLOCK.fullmatch(end)) or start >= end:
            raise ValueError


def login(*args):
    return subprocess.run(
        [LOGINCTL, "--no-pager", *args], check=True, timeout=2, text=True,
        stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
        env={"LC_ALL": "C"},
    ).stdout


def sessions(uid):
    ids = login("show-user", str(uid), "--property=Sessions", "--value").split()
    active = []
    complete = True
    for sid in ids:
        if not re.fullmatch(r"[a-zA-Z0-9_]+", sid):
            complete = False
            continue
        try:
            text = login("show-session", sid, "--property=User", "--property=Type", "--property=Class",
                         "--property=Remote", "--property=Active", "--property=LockedHint")
            info = dict(line.split("=", 1) for line in text.splitlines())
            if not {"User", "Type", "Class", "Remote", "Active", "LockedHint"} <= info.keys():
                complete = False
                continue
        except (OSError, ValueError, subprocess.SubprocessError):
            complete = False
            continue
        if (info.get("User") == str(uid) and info.get("Class") == "user"
                and info.get("Remote") == "no" and info.get("Type") in ("wayland", "x11")
                and info.get("Active") == "yes" and info.get("LockedHint") == "no"):
            active.append(sid)
    return active, complete


class Monitor:
    def __init__(self, config, state, runtime):
        self.config, self.state, self.runtime = config, state, runtime
        self.previous = {}

    def quota(self, uid, limit, now, tick, active):
        path = self.state / f"{uid}.json"
        date = now.date().isoformat()
        try:
            record = load(path)
        except FileNotFoundError:
            record = {"date": date, "seconds": 0}
        if type(record.get("seconds")) is not int or record["seconds"] < 0:
            raise ValueError
        if record.get("date") != date:
            record = {"date": date, "seconds": 0}
        previous = self.previous.pop(uid, None)
        if active and previous and previous[0] == date:
            elapsed = tick - previous[1]
            # CLOCK_MONOTONIC excludes suspend. Never extrapolate after missed checks.
            if 0 < elapsed <= INTERVAL * 3:
                record["seconds"] += elapsed
        if active:
            self.previous[uid] = (date, tick)
        save(path, record)
        return max(0, 60 * limit - record["seconds"])

    def check(self, uid, policy, now, tick):
        active, complete = sessions(uid)
        window = policy["schedule"].get(DAYS[now.weekday()])
        inside = bool(window and window["start"] <= now.strftime("%H:%M") < window["end"])
        status = {"version": 1, "observedAt": int(now.timestamp()), "date": now.date().isoformat()}
        if "dailyMinutes" in policy:
            status["dailyMinutes"] = policy["dailyMinutes"]
            status["remainingSeconds"] = self.quota(uid, policy["dailyMinutes"], now, tick, bool(active))
        else:
            self.previous.pop(uid, None)
        blocked = not inside or status.get("remainingSeconds") == 0
        if blocked:
            for sid in active:
                try:
                    login("lock-session", sid)
                except (OSError, ValueError, subprocess.SubprocessError):
                    complete = False
        if not complete:
            # A disappearing session must not prevent requests to other sessions.
            # Discard the previous snapshot rather than report partial success.
            (self.runtime / f"{uid}.json").unlink(missing_ok=True)
            return
        # A request is not a confirmation that a compositor has locked.
        status["requested"] = blocked and bool(active)
        save(self.runtime / f"{uid}.json", status, owner=uid)

    def poll(self):
        configured = set()
        for path in self.config.glob("*.json"):
            if not re.fullmatch(r"[1-9][0-9]{0,9}", path.stem):
                continue
            uid = int(path.stem)
            if not 1000 <= uid < 4294967295 or uid == 65534:
                continue
            try:
                policy = load(path)
                validate(policy)
                configured.add(uid)
                self.check(uid, policy, dt.datetime.now(), int(time.monotonic()))
            except (OSError, ValueError, subprocess.SubprocessError):
                self.previous.pop(uid, None)
                (self.runtime / path.name).unlink(missing_ok=True)
        for path in self.runtime.glob("*.json"):
            if path.stem not in {str(uid) for uid in configured}:
                path.unlink(missing_ok=True)
        for uid in self.previous.keys() - configured:
            del self.previous[uid]


def main():
    monitor = Monitor(Path("/etc") / NAME, Path("/var/lib") / NAME, Path("/run") / NAME)
    while True:
        monitor.poll()
        time.sleep(INTERVAL)


if __name__ == "__main__":
    main()
