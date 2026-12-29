"""Backend tests use only temporary directories and simulated logind sessions."""
import datetime as dt
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import call, patch

from backend import monitor as m


class MonitorTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        directories = [Path(temp.name) / name for name in ("config", "state", "runtime")]
        for directory in directories:
            directory.mkdir()
        self.service = m.Monitor(*directories)
        self.status = self.service.runtime / "1000.json"
        self.policy = {"version": 1, "supervised": True, "enforce": True,
                       "schedule": {"mon": {"start": "10:00", "end": "12:00"}}}
        self.now = dt.datetime(2026, 12, 28, 11)
        self.login = self.mock("login")
        self.chown = self.mock("os.fchown")
        self.sessions = self.mock("sessions")
        self.sessions.return_value = (["1", "2"], True)

    def mock(self, name):
        patcher = patch("backend.monitor." + name)
        self.addCleanup(patcher.stop)
        return patcher.start()

    def check(self, tick, hour=11):
        self.service.check(1000, self.policy, self.now.replace(hour=hour), tick)
        return m.load(self.status)

    def test_schedule(self):
        self.assertFalse(self.check(1, 10)["requested"])
        self.assertFalse(self.check(2, 11)["requested"])
        self.login.assert_not_called()
        self.assertTrue(self.check(3, 12)["requested"])
        self.assertTrue(self.check(4, 12)["requested"])
        self.assertEqual(self.login.call_args_list, [call("lock-session", "1"), call("lock-session", "2")] * 2)
        self.assertFalse(list(self.service.state.iterdir()))
        self.assertEqual(self.status.stat().st_mode & 0o777, 0o400)
        self.assertEqual(self.chown.call_args.args[1], 1000)

    def test_partial_checks_do_not_claim_success(self):
        self.check(0)
        self.sessions.return_value = (["2"], False)
        self.service.check(1000, self.policy, self.now.replace(hour=12), 5)
        self.login.assert_called_once_with("lock-session", "2")
        self.assertFalse(self.status.exists())

        self.sessions.return_value = (["1", "2"], True)
        self.check(10)
        self.login.reset_mock()
        self.login.side_effect = [subprocess.CalledProcessError(1, "fake"), ""]
        self.service.check(1000, self.policy, self.now.replace(hour=12), 15)
        self.assertEqual(self.login.call_args_list, [call("lock-session", "1"), call("lock-session", "2")])
        self.assertFalse(self.status.exists())

    def test_quota(self):
        self.policy["dailyMinutes"] = 1
        self.assertEqual(self.check(0)["remainingSeconds"], 60)
        for tick in range(5, 61, 5):
            status = self.check(tick)
            self.assertEqual(status["remainingSeconds"], 60 - tick)
            self.assertEqual(status["requested"], tick == 60)
        self.service.previous.clear()
        self.assertEqual(self.check(70)["remainingSeconds"], 0)
        self.now += dt.timedelta(days=1)
        self.assertEqual(self.check(75)["remainingSeconds"], 60)
        self.assertTrue(self.check(80)["requested"])  # Tuesday has no window

    def test_no_charge_for_gap_or_lock(self):
        self.policy["dailyMinutes"] = 5
        self.check(0)
        self.sessions.return_value = ([], True)
        self.assertEqual(self.check(5)["remainingSeconds"], 300)
        self.sessions.return_value = (["3"], True)
        self.assertEqual(self.check(10)["remainingSeconds"], 300)
        self.assertEqual(self.check(110)["remainingSeconds"], 300)
        self.assertEqual(self.check(115)["remainingSeconds"], 295)

    def test_explicit_enrollment_only(self):
        for name in ("0", "123", "65534", "01", "name", "4294967295"):
            m.save(self.service.config / (name + ".json"), self.policy)
        for key, value in (("supervised", 1), ("enforce", False), ("version", 2),
                           ("dailyMinutes", True), ("dailyMinutes", 0), ("dailyMinutes", 1441),
                           ("schedule", {"mon": {"start": "25:00", "end": "24:00"}})):
            m.save(self.service.config / "1000.json", dict(self.policy, **{key: value}))
            self.service.poll()
        self.sessions.assert_not_called()
        m.save(self.service.config / "1000.json", self.policy)
        self.service.poll()
        self.sessions.assert_called_once_with(1000)
        self.assertTrue(self.status.exists())
        self.sessions.side_effect = subprocess.TimeoutExpired("fake", 2)
        self.service.poll()
        self.assertFalse(self.status.exists())


class SessionTests(unittest.TestCase):
    @patch("backend.monitor.login")
    def test_filter(self, login):
        template = "User=1000\nClass=user\nType=wayland\nRemote=no\nActive=yes\nLockedHint=no"
        login.side_effect = ["1 2 3 4 5 6 7 8", template, template.replace("wayland", "x11"),
                             template.replace("1000", "1001"), template.replace("user", "greeter"),
                             template.replace("wayland", "tty"), template.replace("Remote=no", "Remote=yes"),
                             template.replace("Active=yes", "Active=no"),
                             template.replace("LockedHint=no", "LockedHint=yes")]
        self.assertEqual(m.sessions(1000), (["1", "2"], True))


    @patch("backend.monitor.login")
    def test_session_disappears_during_lookup(self, login):
        login.side_effect = ["1 2", subprocess.CalledProcessError(1, "fake"),
                             "User=1000\nClass=user\nType=wayland\nRemote=no\nActive=yes\nLockedHint=no"]
        self.assertEqual(m.sessions(1000), (["2"], False))
