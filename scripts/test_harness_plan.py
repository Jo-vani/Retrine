import errno
import importlib.util
import io
import json
import os
import plistlib
import select
import shutil
import signal
import sqlite3
import subprocess
import sys
import threading
import time
from contextlib import contextmanager, nullcontext, redirect_stderr, redirect_stdout
from pathlib import Path
from tempfile import TemporaryDirectory
from types import MappingProxyType, SimpleNamespace
import unittest
from unittest.mock import patch


ROOT = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("harness_plan", ROOT / "scripts/harness-plan.py")
planner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(planner)


receipt_snapshots = planner.receipt_snapshots
REGISTRY = {h["name"]: h for h in planner.HARNESSES}
LOCALES = ("en", "ko", "es", "vi", "ru", "zh-Hans", "cs", "uk", "pl", "it")


def locale_table(locale):
    return f"tweak/layout/Library/Application Support/Retrine.bundle/{locale}.lproj/Localizable.strings"


def setUpModule():
    tmp = TemporaryDirectory()
    unittest.addModuleCleanup(tmp.cleanup)
    env = patch.dict(os.environ, VITRINE_BUILD_LEASE_BIN=os.devnull, VITRINE_BUILD_LEASE_HELD="0",
                     VITRINE_RECEIPT_DIR=tmp.name, GITHUB_STEP_SUMMARY="")
    env.start()
    unittest.addModuleCleanup(env.stop)
    snapshots = patch.object(planner, "receipt_snapshots", return_value={})
    snapshots.start()
    unittest.addModuleCleanup(snapshots.stop)


class BuildLease(unittest.TestCase):
    def test_slots_for_selected_harnesses(self):
        with patch.dict(os.environ, OPT_IN="1", OPT_OUT="0"):
            for entry, slots in [
                ({"simulator": True}, 2), ({"simulator": "OPT_IN"}, 2), ({"simulator": "OPT_OUT"}, 1),
                ({"kind": "simulator"}, 2), ({"tier": "sim"}, 2), ({"kind": "catalyst"}, 1),
            ]:
                with self.subTest(entry=entry):
                    self.assertEqual(planner.build_lease_slots([{}, entry]), slots)
        self.assertEqual(planner.build_lease_slots([{}, {"kind": "host"}, {"kind": "catalyst"}]), 1)

    def mixed_run(self, held="0", *, jobs=1, failure=None, lease=True, fast=False):
        events = []
        entries = [dict(name="Sim", dir="sim", simulator=True, run="sim"),
                   dict(name="Host", dir="host", run="host"), dict(name="Other", dir="other", run="other")]

        def launch(command, **kwargs):
            slots = command[command.index("--slots") + 1]
            self.assertEqual("--timeout" in command, held == "1")
            events.append("acquire " + slots)

            def wait():
                with patch.dict(os.environ, VITRINE_BUILD_LEASE_HELD=slots):
                    if failure == ("lease", slots):
                        return 124
                    code = planner.main(command[command.index(planner.__file__) + 1:])
                events.append("release " + slots)
                return code

            return SimpleNamespace(wait=wait)

        def run(command, **kwargs):
            events.append(command)
            if failure == ("signal", command):
                raise planner.HarnessInterrupted(signal.SIGTERM)
            return int(command == failure)

        def pool():
            events.append("pool")
            return nullcontext()

        out = io.StringIO()
        with TemporaryDirectory() as root:
            summary = Path(root) / "summary"
            with patch.dict(os.environ, VITRINE_BUILD_LEASE_BIN=sys.executable if lease else os.devnull,
                            VITRINE_BUILD_LEASE_HELD=held, HOME=root, GITHUB_STEP_SUMMARY=str(summary)), \
                    patch.multiple(planner, HARNESSES=entries, run_harness=run, simulator_pool=pool), \
                    patch.object(subprocess, "Popen", launch), redirect_stdout(out), redirect_stderr(io.StringIO()):
                flags = ["--fail-fast"] if fast else []
                code = planner.main(["run", "--shard", "1/2", "-j", str(jobs), *flags,
                                     "--names", "Sim,Host,host,Other"])
            table = summary.read_text()
            self.assertIn("## Harnesses 1/2", table)
            for text in (table, out.getvalue()):
                self.assertEqual([row.split(" | ")[0][2:] for row in text.splitlines()
                                  if row.startswith("| ")][2:], ["Sim", "Host", "Other"])
        return code, events, table

    def test_mixed_releases_before_upgrade_and_respects_parent(self):
        for held, expected in [
            ("0", ["acquire 1", "host", "other", "release 1", "acquire 2", "pool", "sim", "release 2"]),
            ("1", ["host", "other", "acquire 2", "pool", "sim", "release 2"]),
            ("2", ["host", "other", "pool", "sim"]),
        ]:
            with self.subTest(held=held):
                code, events, table = self.mixed_run(held)
                self.assertEqual((code, events), (0, expected))
                self.assertEqual(table.count("| PASS |"), 3)

    def test_host_failure_never_starts_simulator(self):
        for jobs in (1, 2):
            for lease in (True, False):
                for fast in (True, False):
                    with self.subTest(jobs=jobs, lease=lease, fast=fast):
                        code, events, table = self.mixed_run(jobs=jobs, lease=lease, fast=fast, failure="host")
                        self.assertEqual(code, 1)
                        self.assertNotIn("acquire 2", events)
                        self.assertNotIn("pool", events)
                        self.assertIn("| Sim | SKIPPED |", table)
                        if not fast:
                            self.assertIn("| Other | PASS |", table)

    def test_phase_interrupt_and_lease_errors_propagate(self):
        for phase, slot in (("host", "1"), ("sim", "2")):
            self.assertEqual(self.mixed_run(failure=("signal", phase))[0], 143)
            self.assertEqual(self.mixed_run(failure=("lease", slot))[0], 124)

    def test_held_slots_and_missing_binary_respect_jobs(self):
        entries = [dict(name=n, dir=n, run=n, weight=1) for n in ("A", "B", "C")]
        with TemporaryDirectory() as home:
            for held, flags, parallel in [("0", [], True), ("1", [], False), ("1", ["--jobs", "2"], True),
                                          ("2", [], True)]:
                lease = sys.executable if held != "0" else str(Path(home) / "missing")
                modes = set()

                def run(command, **kwargs):
                    modes.add(kwargs.get("output") is not None)
                    return 0

                with self.subTest(held=held, flags=flags), patch.object(planner, "HARNESSES", entries), \
                        patch.dict(os.environ, HOME=home, GITHUB_STEP_SUMMARY="", VITRINE_BUILD_LEASE_BIN=lease,
                                   VITRINE_BUILD_LEASE_HELD=held), patch.object(planner, "DEFAULT_JOBS", 2), \
                        patch.object(subprocess, "Popen", side_effect=AssertionError("unexpected lease")), \
                        patch.object(planner, "run_harness", run), redirect_stdout(io.StringIO()):
                    self.assertEqual(planner.main(["run", *flags, "--names", "A,B,C"]), 0)
                    self.assertEqual(modes, {parallel})


class ReceiptRuntime(unittest.TestCase):
    def test_kernel_release_only_identifies_host_runs(self):
        with patch.object(sys, "platform", "darwin"), \
                patch.object(planner.platform, "machine", return_value="arm64"), \
                patch.object(planner.platform, "release", return_value="25.1.0"), \
                patch.object(subprocess, "check_output", side_effect=["Build version 17A", "Build version 17A", "clang"]), \
                patch.object(planner, "simctl_output", return_value='{"runtimes": []}'):
            self.assertEqual(planner.receipt_runtime(True), ["sim", "arm64", "17A", []])
            self.assertEqual(planner.receipt_runtime(False), ["host", "arm64", "25.1.0", "17A", "clang"])


class Receipts(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name) / "repo"
        self.store = Path(tmp.name) / "receipts"
        self.host = dict(name="Demo", dir="demo", run="host", inputs=["tweak/Sources/Demo.h"])
        self.sim = dict(name="Tablet", dir="demo", run="tablet", simulator=True, mixed=True,
                        inputs=["tweak/Sources/Demo.h"])
        self.entries = [self.host, self.sim]
        self.files = ["harness/demo/fixture", "harness/sim-pool.py",
                      "tweak/Sources/Demo.h", planner.PLANNER_PATH]
        for file in self.files:
            path = self.root / file
            path.parent.mkdir(parents=True, exist_ok=True)
            path.touch()
        (self.root / ".gitignore").write_text("*.ignored\n")
        subprocess.run(["git", "init", "-q"], cwd=self.root, check=True)
        self.runtime = "A"
        for mock in (patch.dict(os.environ, HOME=tmp.name, VITRINE_RECEIPT_DIR=str(self.store)),
                     patch.multiple(planner, REPO=self.root, HARNESSES=self.entries,
                                    receipt_snapshots=receipt_snapshots,
                                    receipt_runtime=lambda sim: ["sim" if sim else "host", self.runtime]),
                     patch.object(planner, "print_new_crashes"), patch.object(planner, "simulator_pool")):
            mock.start()
            self.addCleanup(mock.stop)

    def run_names(self, names="Demo", reuse=False, result=0, jobs=1):
        flags = ["--reuse-receipts"] if reuse else []
        self.out, self.err = io.StringIO(), io.StringIO()
        with redirect_stdout(self.out), redirect_stderr(self.err), \
                patch.object(planner, "run_harness", side_effect=result if not isinstance(result, int) else None,
                             return_value=result) as run:
            code = planner.main(["run", "-j", str(jobs), "--names", names, *flags])
        self.executed = [call.args[0] for call in run.call_args_list]
        return code

    def test_reuse_without_lease_survives_worktree_and_generated_files(self):
        self.assertEqual(self.run_names(), 0)
        for file in ("__pycache__/code", "build/output", ".build/output", "data.ignored"):
            path = self.root / "harness/demo" / file
            path.parent.mkdir(exist_ok=True)
            path.touch()
        (self.root / planner.PLANNER_PATH).write_text("changed")
        copy = shutil.copytree(self.root, self.root.parent / "copy")
        with patch.object(planner, "REPO", copy), patch.dict(os.environ, VITRINE_BUILD_LEASE_BIN=sys.executable), \
                patch.object(planner, "leased_phase", side_effect=AssertionError("unexpected lease")):
            self.assertEqual(self.run_names(reuse=True), 0)
        self.assertEqual(self.executed, [])
        self.assertIn("=== Demo: REUSED (receipt)", self.out.getvalue())
        self.assertIn("| Demo | REUSED (receipt) |", self.out.getvalue())

    def test_unrelated_tweak_makefile_edit_preserves_receipt(self):
        makefile = self.root / "tweak/Makefile"
        makefile.touch()
        self.assertEqual(self.run_names("Tablet"), 0)
        makefile.write_text("changed")
        self.assertEqual(self.run_names("Tablet", reuse=True), 0)
        self.assertEqual(self.executed, [])

    def test_file_registry_mode_and_runtime_changes_invalidate(self):
        self.host["simulator"] = "DEMO_SIM"
        self.assertEqual(self.run_names(), 0)
        for file in self.files[:-1]:
            with self.subTest(file=file):
                (self.root / file).write_text("changed")
                self.assertEqual(self.run_names(reuse=True), 0)
                self.assertEqual(self.executed, ["host"])
        self.host["run"] = "updated"
        self.assertEqual(self.run_names(reuse=True), 0)
        self.assertEqual(self.executed, ["updated"])
        self.runtime = "B"
        self.assertEqual(self.run_names(reuse=True), 0)
        self.assertEqual(self.executed, ["updated"])
        with patch.dict(os.environ, DEMO_SIM="1"):
            self.assertEqual(self.run_names(reuse=True), 0)
            self.assertEqual(self.executed, ["updated"])

    def test_locale_edit_invalidates_the_receipts_of_its_readers(self):
        for locale in LOCALES:
            table = self.root / locale_table(locale)
            table.parent.mkdir(parents=True)
            table.touch()
        for name, script, read in (("SponsorBlock screens", "harness/onboarding/sponsorblock-check.sh", LOCALES),
                                   ("Update page", "harness/update/page-check.sh", ("en", "ko"))):
            self.entries.append(REGISTRY[name])
            (self.root / script).parent.mkdir()
            (self.root / script).touch()
            self.assertEqual(self.run_names(name), 0)
            for locale in LOCALES:
                with self.subTest(name=name, locale=locale):
                    (self.root / locale_table(locale)).write_text(f"edited for {name}")
                    self.assertEqual(self.run_names(name, reuse=True), 0)
                    self.assertEqual(self.executed, ["sh " + script] if locale in read else [])

    def test_imported_header_edit_invalidates_selected_receipt(self):
        self.host.pop("inputs")
        self.host["run"] = "bash harness/demo/build.sh"
        (self.root / "harness/demo/build.sh").write_text("clang harness/demo/use.m\n")
        header = self.root / "tweak/Sources/Demo.h"
        header.write_text("#define SGProbe 1\n")
        (self.root / "harness/demo/use.m").write_text('#import "Demo.h"\nint n = SGProbe;\n')
        self.assertEqual(self.run_names(), 0)
        header.write_text("#define SGProbe 2\n")
        with patch.object(subprocess, "check_output", return_value=b"#define SGProbe 1\n"):
            selected, _, _ = planner.plan(planner.build_index(), ["tweak/Sources/Demo.h"], False, base="a"*40)
        self.assertIn("Demo", [h["name"] for h in selected])
        self.assertEqual(self.run_names(reuse=True), 0)
        self.assertEqual(self.executed, ["bash harness/demo/build.sh"])

    def test_reduced_runs_do_not_cover_normal_run(self):
        for flag in ("HARNESS_DEVICE_PHASE", "SG_LYRICS_CLOCK_ONLY", "ONLY_GUARD", "OFFLINE_PREMIUM_CASES",
                     "MEANING_UI_ONLY", "REVIEW_REGRESSIONS", "PLAYER_MAIN", "ARTIST_SKIP_SOURCE", "ARTIST_SKIP"):
            with self.subTest(flag=flag), patch.dict(os.environ, {flag: "1"}):
                self.assertEqual(self.run_names(reuse=True), 0)
                self.assertEqual(self.executed, ["host"])
        self.assertEqual(self.run_names(reuse=True), 0)
        self.assertEqual(self.executed, ["host"])

    def test_rerun_failure_invalidates_previous_pass(self):
        self.assertEqual(self.run_names(), 0)
        self.assertEqual(self.run_names(result=1), 1)
        self.assertEqual(self.run_names(reuse=True), 0)
        self.assertEqual(self.executed, ["host"])

    def test_newer_failure_after_unlock_cannot_be_overwritten_by_ongoing_phase(self):
        self.entries.append(dict(name="Later", dir="demo", run="later"))
        original = planner.harness_locks
        for name, selection, jobs in (("Demo", "Demo,Later", 1), ("Demo", "Demo,Later", 2),
                                      ("Tablet", "Tablet", 1)):
            failures = []

            @contextmanager
            def interleave(harness, **kwargs):
                with original(harness, **kwargs):
                    yield
                if harness["name"] == name and not failures:
                    if name == "Tablet" and not list(self.store.glob("tablet/*.json")):
                        return
                    with patch.object(planner, "harness_locks", original), \
                            patch.object(planner, "run_harness", return_value=1):
                        failures.append(planner.main(["run", "-j1", "--names", name]))

            with self.subTest(name=name, jobs=jobs), patch.object(planner, "harness_locks", interleave):
                self.assertEqual(self.run_names(selection, jobs=jobs), 0)
                self.assertEqual(failures, [1])
            self.assertEqual(self.run_names(name, reuse=True), 0)
            self.assertTrue(self.executed)

    def test_digest_error_does_not_prevent_other_invalidation_or_publication(self):
        self.entries.append(dict(name="Other", dir="other", run="other", inputs=["tweak/Sources/Demo.h"]))
        self.assertEqual(self.run_names(), 0)
        original = planner.git_paths

        def deleted_file(*args):
            paths = original(*args)
            if args[0] == "ls-files":
                paths.add("harness/other/deleted")
            return paths

        with patch.object(planner, "git_paths", deleted_file):
            self.assertEqual(self.run_names("Other,Demo", result=[0, 1]), 1)
            self.assertIn("deleted", self.err.getvalue())
            self.assertEqual(self.run_names("Other,Demo", reuse=True), 0)
            self.assertEqual(self.executed, ["other", "host"])
            self.assertEqual(self.run_names("Other,Demo", reuse=True), 0)
            self.assertEqual(self.executed, ["other"])
            self.assertEqual(self.check("--scope", "host")[0], 2)

    def test_simctl_child_override_does_not_cover_normal_app(self):
        with patch.dict(os.environ, SIMCTL_CHILD_HARNESS_VOLUME="0"):
            self.assertEqual(self.run_names("Tablet"), 0)
        self.assertEqual(self.run_names("Tablet", reuse=True), 0)
        self.assertEqual(self.executed, ["export HARNESS_DEVICE_PHASE=iphone; tablet",
                                         "export HARNESS_DEVICE_PHASE=ipad; tablet"])

    def test_invalid_python_runner_warns_and_runs_but_cannot_certify(self):
        self.host["run"] = "python3 harness/demo/broken.py"
        (self.root / "harness/demo/broken.py").write_text("if :\n")
        self.entries.append(dict(name="Other", dir="other", run="other"))
        self.assertEqual(self.run_names("Demo,Other", reuse=True, jobs=2), 0)
        self.assertCountEqual(self.executed, ["python3 harness/demo/broken.py", "other"])
        self.assertIn("invalid syntax", self.err.getvalue())
        self.assertEqual(self.check()[0], 2)
        self.assertIn("broken.py", self.err.getvalue())
        self.assertNotIn("Traceback", self.err.getvalue())

    def test_mixed_requires_both_passes(self):
        for results in ([1, 0], [0, 1]):
            self.assertEqual(self.run_names("Tablet", result=results), 1)
            self.assertEqual(list(self.store.rglob("*.json")), [])
        self.assertEqual(self.run_names("Tablet", result=[0, 0]), 0)
        self.assertEqual(self.run_names("Tablet", reuse=True), 0)
        self.assertEqual(self.executed, [])

    def test_inputs_changing_during_run_record_neither_digest(self):
        def change(command):
            (self.root / "harness/demo/fixture").write_text("changed")
            return 0

        self.assertEqual(self.run_names(result=change), 0)
        self.assertEqual(list(self.store.rglob("*.json")), [])

    def test_unreadable_malformed_and_mismatched_receipts_rerun(self):
        self.assertEqual(self.run_names(), 0)
        path, = self.store.rglob("*.json")
        good = json.loads(path.read_text())
        for bad in ("{", "[]", json.dumps(dict(good, name="other")), json.dumps(dict(good, digest="x")),
                    json.dumps(dict(good, runtime=["other"])), json.dumps(dict(good, timestamp=None))):
            path.write_text(bad)
            self.assertEqual(self.run_names(reuse=True), 0)
            self.assertEqual(self.executed, ["host"])
        path.unlink()
        path.mkdir()
        self.assertEqual(self.run_names(reuse=True), 0)
        self.assertEqual(self.executed, ["host"])
        self.assertIn("warning:", self.err.getvalue())

    def test_digest_and_atomic_write_failures_do_not_change_result(self):
        self.assertEqual(self.run_names(), 0)
        with patch.object(planner, "receipt_runtime", side_effect=OSError("no toolchain")):
            self.assertEqual(self.run_names(reuse=True), 0)
            self.assertEqual(self.executed, ["host"])
            self.assertIn("no toolchain", self.err.getvalue())
        with patch.object(Path, "replace", side_effect=OSError("disk full")):
            self.assertEqual(self.run_names(), 0)
            self.assertIn("disk full", self.err.getvalue())
        self.assertFalse(any(path.is_file() for path in self.store.rglob("*")))

    def check(self, *flags, changed="tweak/Sources/Demo.h", actual="b", dirty=False, drift=None):
        original = subprocess.check_output
        evaluated = False

        def git(command, **kwargs):
            nonlocal evaluated
            if command[1] == "rev-parse":
                if evaluated and drift == "head":
                    return "c" * 40
                return (actual if command[-1].startswith("HEAD") else command[-1][0]) * 40
            if command[1] == "status" and not dirty:
                return b" M harness/demo/fixture" if evaluated and drift == "tree" else b""
            if command[1] == "diff":
                evaluated = True
                self.assertIn("--no-renames", command)
                return changed.encode()
            if command[1] == "show":
                if command[2].endswith(":tweak/Sources/Demo.h"):
                    return b""
                self.assertEqual(command[2], "a" * 40 + ":" + planner.PLANNER_PATH)
                return b"HARNESSES = []\n"
            return original(command, **kwargs)

        out, self.err = io.StringIO(), io.StringIO()
        with patch.object(subprocess, "check_output", git), redirect_stdout(out), redirect_stderr(self.err):
            code = planner.main(["check-receipts", "--base", "a" * 40, "--head", "b" * 40, *flags])
        return code, out.getvalue()

    def test_check_rejects_head_or_worktree_drift_during_evaluation(self):
        self.assertEqual(self.run_names(), 0)
        for drift in ("head", "tree"):
            with self.subTest(drift=drift):
                self.assertEqual(self.check("--scope", "host", drift=drift)[0], 2)
                self.assertIn("working tree", self.err.getvalue())

    def test_check_reports_covered_missing_scopes_and_tiers(self):
        self.assertEqual(self.run_names(), 0)
        code, report = self.check("--json")
        self.assertEqual((code, json.loads(report)), (1, {"covered": ["Demo"], "missing": ["Tablet"]}))
        self.assertEqual(self.check("--scope", "host")[0], 0)
        self.assertIn("Tablet", self.check("--scope", "sim")[1])
        with patch.object(planner, "WEEKLY_ONLY", {"Tablet"}):
            self.assertEqual(self.check("--tier", "full")[0], 0)
        self.assertEqual(self.check(changed="")[0], 0)

    def test_check_uses_explicit_base_and_rejects_wrong_or_dirty_head(self):
        with patch.dict(os.environ, HARNESS_PLAN_BASE="c" * 40):
            self.assertEqual(self.check(changed=planner.PLANNER_PATH)[0], 1)
        self.assertEqual(self.check(actual="c")[0], 2)
        self.assertEqual(self.check(dirty=True)[0], 2)
        with patch.object(planner, "receipt_runtime", side_effect=OSError("no toolchain")):
            self.assertEqual(self.check()[0], 2)
        with redirect_stderr(io.StringIO()):
            self.assertEqual(planner.main(["check-receipts", "--base", "invalid", "--head", "HEAD"]), 2)


class CrashDiagnostics(unittest.TestCase):
    def test_late_report_watch_is_bounded_and_only_for_possible_crashes(self):
        for name, status, publish, expect_report in [
            ("Fluid clips", -5, True, True), ("Fluid clips", 133, True, True),
            ("SponsorBlock screens", 1, True, True), ("Player visualizer shuffle and heat", 1, False, False),
            ("Fluid clips", 1, True, False),
        ]:
            with self.subTest(name=name, status=status), TemporaryDirectory() as home:
                reports = Path(home) / "Library/Logs/DiagnosticReports"
                reports.mkdir(parents=True)
                elapsed = 0.0

                def advance(seconds):
                    nonlocal elapsed
                    elapsed += seconds
                    self.assertLessEqual(elapsed, 10)
                    if publish and elapsed >= 3 and not (reports / "late.ips").exists():
                        (reports / "late.ips").write_text('{}\n{"procName":"LateApp"}')

                output = io.StringIO()
                with patch.dict(planner.os.environ, HOME=home, GITHUB_STEP_SUMMARY=""), \
                        patch.object(planner, "build_index", side_effect=AssertionError("cmd_run must not call build_index")), \
                        patch.object(planner, "check_preference_lock_coverage"), \
                        patch.object(planner, "harness_locks", return_value=nullcontext()), \
                        patch.object(planner, "run_harness", return_value=status), \
                        patch.object(planner.time, "monotonic", side_effect=lambda: elapsed), \
                        patch.object(planner.time, "sleep", side_effect=advance), redirect_stdout(output):
                    self.assertEqual(planner.cmd_run(SimpleNamespace(names=[name], shard="unit")), 1)
                self.assertEqual(output.getvalue().count("Process: LateApp"), int(expect_report))
                if expect_report:
                    self.assertLess(elapsed, 10)
                else:
                    self.assertEqual(elapsed, 0 if publish else 10)

    def test_failed_harness_prints_only_its_new_reports(self):
        with TemporaryDirectory() as home:
            reports = Path(home) / "Library/Logs/DiagnosticReports"
            reports.mkdir(parents=True)

            def report(name, triggered=False):
                body = {
                    "procName": name,
                    "exception": {"type": "EXC_BREAKPOINT", "signal": "SIGTRAP", "message": "fixture trap"},
                    "termination": {"namespace": "SIGNAL", "code": 5, "indicator": "Trace/BPT trap: 5"},
                    "usedImages": [{"name": "HarnessKit"}],
                    "threads": [{"frames": [{"symbol": "OtherThread"}]},
                                {"frames": [{"imageIndex": 0, "symbol": f"check{i}"} for i in range(16)]}],
                    "privateData": "not part of the summary",
                }
                if triggered:
                    body["threads"][1]["triggered"] = True
                else:
                    body["faultingThread"] = 1
                (reports / (name + ".ips")).write_text('{"bug_type":"309"}\n' + json.dumps(body))

            report("BeforeRun")
            entries = [dict(name=n, dir=n, run=n) for n in ("Pass", "Fail")]

            def run(command):
                if command == "Pass":
                    report("DuringSuccess")
                    return 0
                # Appending to an older report does not make it a new crash.
                with (reports / "BeforeRun.ips").open("a") as f:
                    f.write("\n")
                report("HostCrash")
                report("SimulatorCrash", triggered=True)
                return 1

            output = io.StringIO()
            with patch.dict(planner.os.environ, HOME=home, GITHUB_STEP_SUMMARY=""), \
                    patch.object(planner, "HARNESSES", entries), \
                    patch.object(planner, "build_index", side_effect=AssertionError("cmd_run must not call build_index")), \
                    patch.object(planner, "check_preference_lock_coverage"), \
                    patch.object(planner, "harness_locks", return_value=nullcontext()), \
                    patch.object(planner, "run_harness", side_effect=run), redirect_stdout(output):
                result = planner.cmd_run(SimpleNamespace(names=["Pass,Fail"], shard="unit"))
            self.assertEqual(result, 1)
            text = output.getvalue()
            for expected in ("HostCrash", "SimulatorCrash", "EXC_BREAKPOINT", "SIGTRAP",
                             "fixture trap", "Trace/BPT trap: 5", "HarnessKit", "check14"):
                self.assertIn(expected, text)
            for excluded in ("BeforeRun", "DuringSuccess", "OtherThread", "check15", "not part of the summary"):
                self.assertNotIn(excluded, text)
            self.assertEqual(len(list(reports.glob("*.ips"))), 4)


class IndexSnapshots(unittest.TestCase):
    def repository(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        root = Path(tmp.name)
        (root / "tweak/Sources").mkdir(parents=True)
        (root / "harness/demo").mkdir(parents=True)
        return root

    def deps(self, root, imports):
        (root / "harness/demo/main.m").write_text("".join(f'#import "{name}"\n' for name in imports))
        harness = {"dir": "demo", "run": "true"}
        with patch.multiple(planner, REPO=root, HARNESSES=[harness]):
            return planner.build_index()[0]["deps"]

    def test_changed_import_and_new_header_between_builds(self):
        root = self.repository()
        (root / "tweak/Sources/Old.h").touch()
        self.assertEqual(self.deps(root, ["Old.h", "New.h"]), ["tweak/Sources/Old.h"])
        (root / "tweak/Sources/New.h").touch()
        self.assertEqual(self.deps(root, ["New.h"]), ["tweak/Sources/New.h"])

    def test_shell_comments_are_not_source_or_continuations(self):
        root = self.repository()
        for name in ("Comment", "Doc", "Single", "Double", "Import", "Include", "Live"):
            (root / f"tweak/Sources/{name}.h").touch()
        (root / "harness/demo/build.sh").write_text(
            "  # ../../tweak/Sources/Comment.h \\\n"
            "cat ../../tweak/Sources/Live.h\n"
            "cat <<'EOF'\n# ../../tweak/Sources/Doc.h\nEOF\n"
            "echo 'a\n# ../../tweak/Sources/Single.h\nb'\n"
            'echo "a\n# ../../tweak/Sources/Double.h\nb"\n'
            '#import "Import.h"\n#include "Include.h"\n')
        with patch.object(planner, "REPO", root):
            files, _, _ = planner.script_refs("harness/demo/build.sh", "harness/demo")
        self.assertEqual(files, {f"tweak/Sources/{name}.h" for name in
                                 ("Doc", "Single", "Double", "Import", "Include", "Live")})

    def test_relative_source_tree_assignment_covers_unlisted_sources(self):
        root = self.repository()
        source = root / "tweak/Sources/Engine"
        source.mkdir()
        (source / "Extra.m").touch()
        (root / "harness/demo/build.sh").write_text("ENGINE=../../tweak/Sources/Engine\n")
        with patch.multiple(planner, REPO=root, HARNESSES=[dict(dir="demo", run="sh harness/demo/build.sh")]):
            self.assertEqual(planner.build_index()[0]["deps"], ["tweak/Sources/Engine/Extra.m"])

    def test_imports_follow_repository_root(self):
        for header in ("First.h", "Second.h"):
            root = self.repository()
            (root / "tweak/Sources" / header).touch()
            self.assertEqual(self.deps(root, [header]), ["tweak/Sources/" + header])

    def test_symlink_keeps_lexical_path_and_exact_case(self):
        root = self.repository()
        (root / "Header.h").touch()
        (root / "tweak/Sources/Link").symlink_to(root, target_is_directory=True)
        self.assertEqual(self.deps(root, ["Link/Header.h", "link/Header.h", "Link/header.h"]),
                         ["tweak/Sources/Link/Header.h"])


class HeaderSelection(unittest.TestCase):
    path = "tweak/Sources/Shared.h"
    prefix = "#import <Foundation/Foundation.h>\n"
    base = "a" * 40

    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.header = self.root / self.path
        self.header.parent.mkdir(parents=True)
        self.old = self.prefix
        entries = []
        for name in ("Used", "Unused"):
            directory = self.root / "harness" / name
            directory.mkdir(parents=True)
            (directory / "run.sh").write_text("clang main.m\n")
            (directory / "main.m").write_text('#include "Bridge.h"\n')
            entries.append(dict(name=name, dir=name, run=f"bash harness/{name}/run.sh"))
        self.bridge = self.header.with_name("Bridge.h")
        self.bridge.write_text('#import "Shared.h"\n')
        self.used = self.root / "harness/Used"
        self.use = self.used / "use.m"
        self.use.write_text("int a = SGProbe;\n")

        def show(cmd, **kwargs):
            if cmd != ["git", "show", self.base + ":" + self.path]:
                raise subprocess.CalledProcessError(128, cmd)
            return self.old.encode()

        for mock in (patch.multiple(planner, REPO=self.root, HARNESSES=entries),
                     patch.object(subprocess, "check_output", show),
                     patch.dict(os.environ, HARNESS_PLAN_BASE=self.base)):
            mock.start()
            self.addCleanup(mock.stop)

    def select(self, addition, *other, base=None):
        self.header.write_text(self.prefix + addition)
        selected, _, _ = planner.plan(planner.build_index(), [self.path, *other], False, base=base)
        return [h["name"] for h in selected]

    def test_declarations_and_member_only_uses(self):
        for code, use in [
            ('#define SGProbe @"test"', "SGProbe"), ("#define SGProbe(x) ((x) + 1)", "SGProbe"),
            ("extern NSString * const SGProbe;", "SGProbe"), ("static const int SGProbe = 1;", "SGProbe"),
            ('static NSString * const SGProbe = @"v";', "SGProbe"),
            ("BOOL SGProbe(NSString *key);", "SGProbe"), ("@class SGProbe;", "SGProbe"),
            ("typedef NS_ENUM(NSInteger, SGType) { SGFirst, SGProbe };", "SGProbe"),
            ("enum SGType { SGProbe };", "SGProbe"), ("typedef struct { int probe; } SGType;", "probe"),
            ("@interface SGType : NSObject\n@property (nonatomic) int sgProbe;\n@end", "setSgProbe"),
            ("@protocol SGType\n- (void)sgProbe;\n@end", "sgProbe"),
        ]:
            with self.subTest(code=code):
                self.use.write_text(f'@"{use}"')
                self.assertEqual(self.select(code + "\n"), ["Used"])

    def test_removal_change_union_and_overrides(self):
        self.old += "int SGProbe(void);\n"
        self.assertEqual(self.select(""), ["Used"])
        self.assertEqual(self.select("void SGProbe(int a);\n"), ["Used"])
        for other in ("harness/Unused/main.m", "deleted.h", "tweak/Makefile"):
            (self.root / "tweak/Makefile").touch()
            self.assertEqual(self.select("", other), ["Used", "Unused"])
        for base in ("", "bad", "b"*40):
            self.assertEqual(self.select("", base=base), ["Used", "Unused"])

    def test_plan_and_explain_use_explicit_base(self):
        self.header.write_text(self.prefix + "#define SGProbe 1\n")
        for argv in (["plan", "--changed-from", "-"], ["explain", self.path]):
            with patch.dict(os.environ, HARNESS_PLAN_BASE=""), patch.object(sys, "stdin", io.StringIO(self.path)), \
                    redirect_stdout(io.StringIO()) as out:
                self.assertEqual(planner.main([*argv, "--base", self.base]), 0)
                self.assertIn("narrowed 2 to 1", out.getvalue())
                self.assertIn("Used", out.getvalue())
                self.assertNotIn("Unused", out.getvalue())

    def test_unsafe_edits_keep_all_dependents(self):
        for code in (
            "void SGExtra();", "void SGExtra(Missing *x);", "Missing SGExtra(void);",
            "void SGExtra(int x, int x);", "void SGExtra(void); broken;", "int SGExtra;",
            "static inline int SGExtra(void) { return 0; }", "#include <math.h>", "#pragma once",
            "#if DEBUG\n#endif", "#if DEBUG", "/* unfinished", '@"oops', "#define SGExtra(x) (x",
            "void SGExtra(int x;", "struct SGExtra { Missing field; };", "@protocol SGExtra",
            "#define EOF 1", "void abort(void);", "extern int errno;", "#define SGExtra __LINE__",
            "#define SGExtra __COUNTER__", "#define SGExtra(x) SG##x", "#define SGExtra 1\\\n+2",
            "#define SGExtra 1\n#define SGExtra 2",
        ):
            with self.subTest(code=code):
                self.assertEqual(self.select(code + "\n"), ["Used", "Unused"])
        for context in ("#if FLAG\n{}\n#endif", "#ifdef FLAG\n#else\n{}\n#endif",
                        "#define SGOther SGExtra\n{}",
                        'static inline int f(void) {{return SGExtra;}}\n{}', "#define SGL __LINE__\n{}"):
            with self.subTest(context=context):
                self.old = self.prefix + context.format("// before") + "\n"
                self.assertEqual(self.select(context.format("#define SGExtra 1") + "\n"), ["Used", "Unused"])
        self.old = ""
        self.prefix = ""
        self.assertEqual(self.select("BOOL SGExtra(void);\n"), ["Used", "Unused"])

    def test_indirect_uses_and_token_pasting(self):
        self.use.write_text("")
        (self.used / "run.sh").write_text("clang -Dparam=42 main.m")
        self.assertEqual(self.select("int SGProbe(int param);\n"), ["Used"])
        for flag in ("-DSGProbe=1", "-USGProbe"):
            (self.used / "run.sh").write_text(f"clang {flag} main.m")
            self.assertEqual(self.select("#define SGProbe 2\n"), ["Used"])
        (self.used / "run.sh").write_text("clang main.m")
        for use in ("#define CALL(x) SG##x", 'id s = @"SGProbe";', "int x = SG\\\nProbe;"):
            self.bridge.write_text('#import "Shared.h"\n' + use)
            self.assertEqual(self.select("#define SGProbe 2\n"), ["Used", "Unused"])

    def test_only_preprocessor_pasting_blocks(self):
        (self.used / "README.md").write_text("## Title")
        (self.used / "asset.ttf").write_bytes(b"\0##\xff")
        self.use.write_text('id title = @"## Title";')
        script = self.used / "run.sh"
        script.write_text('echo "${file##*/}"\n')
        self.assertEqual(self.select("#define SGProbe 1\n"), [])
        for source in ("printf '#define JOIN(x) SG##x\\n'", "cat <<'EOF'\n#define JOIN(x) SG##x\nEOF"):
            script.write_text(source)
            self.assertEqual(self.select("#define SGProbe 1\n"), ["Used"])
        script.write_text("python3 harness/Used/generate.py")
        (self.used / "generate.py").write_text("print('#define JOIN(x) SG##x')")
        self.assertEqual(self.select("#define SGProbe 1\n"), ["Used"])

    def test_app_and_harness_walkers(self):
        walk = "void walkRoot(void) { opendir(root); }"
        self.bridge.write_text('#import "Shared.h"\n' + walk)
        self.assertEqual(self.select("// note\n"), [])
        self.use.write_text(walk)
        self.assertEqual(self.select("// note\n"), ["Used"])

    def test_shared_directory_sibling_reader_and_uses(self):
        self.use.write_text("")
        (self.used / "run.sh").write_text("clang harness/Used/main.m")
        (self.used / "sibling.sh").write_text("clang harness/Used/main.m\ncat tweak/Sources/Shared.h")
        sibling = dict(name="Sibling", dir="Used", run="bash harness/Used/sibling.sh")
        with patch.object(planner, "HARNESSES", [*planner.HARNESSES, sibling]):
            self.assertEqual(self.select("#define SGProbe 1\n"), ["Sibling"])
            self.use.write_text("int value = SGProbe;")
            self.assertEqual(self.select("#define SGProbe 1\n"), ["Used", "Sibling"])

    def test_same_header_comments_not_strings(self):
        for context, expected in (("// SGProbe", ["Used"]), ("/* SGProbe */", ["Used"]),
                                  ('#define SGOther @"SGProbe"', ["Used", "Unused"])):
            self.old = self.prefix + context + "\n"
            self.assertEqual(self.select(context + "\n#define SGProbe 1\n"), expected)

    def test_out_pointer_and_block_type_witnesses(self):
        signature = "void SGProbe(Custom **out, void (^picked)(Score score));\n"
        proto = "Custom *SGRead(Score score);\n"
        for prefix, expected in ((proto, ["Used"]), ("// " + proto, ["Used", "Unused"]),
                                 ("#define DECLARE " + proto, ["Used", "Unused"]),
                                 ("#if DEBUG\n" + proto + "#endif\n", ["Used", "Unused"])):
            self.old = self.prefix + prefix
            self.assertEqual(self.select(prefix + signature), expected)
        self.old = self.prefix
        self.assertEqual(self.select(proto + signature), ["Used", "Unused"])
        self.old += proto
        self.assertEqual(self.select(signature + proto), ["Used", "Unused"])
        self.assertEqual(self.select(proto + signature.replace("Score", "Unknown")), ["Used", "Unused"])

    def test_arc_double_pointers_require_parameter_position(self):
        for code in ("NSString **SGProbe(void);", "extern NSString **const SGProbe;",
                     "void SGProbe(NSString **(^done)(int n));"):
            with self.subTest(code=code):
                self.assertEqual(self.select(code + "\n"), ["Used", "Unused"])
        self.assertEqual(self.select("void SGProbe(void (^done)(NSString **out));\n"), ["Used"])

    def test_nullability_only_blocks_pointers(self):
        context = "NSString * _Nullable SGRead(void);\n"
        self.old = self.prefix + context
        for code in ("#define SGProbe(x) ((x) * 2)", "enum { SGProbe };", "int SGProbe(void);"):
            self.assertEqual(self.select(context + code + "\n"), ["Used"])
        for code in ("void SGProbe(NSString *key);", "void SGProbe(void (^done)(int n));"):
            self.assertEqual(self.select(context + code + "\n"), ["Used", "Unused"])

    def test_comments_keep_text_consumers(self):
        self.bridge.write_text('// Shared.h declares the keys.\n#import "Shared.h"\n')
        self.assertEqual(self.select("// comment\n \n"), [])
        for script in ("cat tweak/Sources/Shared.h", "cat tweak/Sources/*.h", "find tweak/Sources -type f",
                       "python3 harness/Used/read.py"):
            with self.subTest(script=script):
                if "python" in script:
                    (self.used / "read.py").write_text('from pathlib import Path\nlist(Path(".").rglob("*.h"))')
                (self.used / "run.sh").write_text(script)
                self.assertEqual(self.select("// comment\n"), ["Used"])
        (self.used / "read.py").unlink()
        (self.used / "run.sh").write_text("clang main.m")
        self.use.write_text('fopen("tweak/Sources/Shared.h", "r");')
        self.assertEqual(self.select("// comment\n"), ["Used"])


class BuildInputSelection(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.index = tuple(MappingProxyType({key: tuple(value) if isinstance(value, list) else value
                                            for key, value in entry.items()})
                          for entry in planner.build_index())

    def test_rtl_comment_does_not_depend_on_planner(self):
        self.assertEqual(planner.selected_for("scripts/harness-plan.py", self.index), [])

    def test_receipt_slugs_unique(self):
        self.assertEqual(len({planner.receipt_slug(h["name"]) for h in self.index}), len(self.index))

    def test_fast_shared_header_selection_keeps_host_and_catalyst(self):
        with patch.dict(os.environ, HEAD_GESTURES_SIM="1"):
            paths = ["tweak/Sources/Core/SGPrefs.h"]
            full, _, _ = planner.plan(self.index, paths, False)
            fast, matrix, _ = planner.plan(self.index, paths, False, tier="fast")
        deferred = {"Tab organizer backup", "Head gestures"}
        self.assertTrue(deferred <= {h["name"] for h in full})
        names = {h["name"] for h in fast}
        self.assertTrue({"Player title notification", "Flag catalog", "Sing model-free"} <= names)
        self.assertTrue(deferred.isdisjoint(names))
        self.assertFalse(any(shard["simulator"] for shard in matrix))

    def test_fast_covers_direct_sing_changes(self):
        paths = ["tweak/Sources/Shared/Sing/SGSingEngine.m"]
        full, _, _ = planner.plan(self.index, paths, False, tier="full")
        fast, _, _ = planner.plan(self.index, paths, False, tier="fast")
        self.assertIn("Sing model-free", [h["name"] for h in full])
        self.assertIn("Sing model-free", [h["name"] for h in fast])

    def test_certification_excludes_only_weekly_subset(self):
        full, _, _ = planner.plan(self.index, [], True, tier="full")
        weekly, _, _ = planner.plan(self.index, [], True, tier="weekly")
        self.assertCountEqual([h["name"] for h in weekly], [h["name"] for h in planner.HARNESSES])
        self.assertCountEqual([h["name"] for h in weekly if h not in full], [
            "Header decoder suspension", "Legacy sheet menus", "Legacy tab bar", "Player background sheet",
            "Artist logo editor", "Page playing bars", "Local cover election", "Page zoom",
        ])

    def test_tier_manifest_matches_selected_matrix(self):
        registered = 190
        for tier, count in (("full", 182), ("weekly", registered)):
            with self.subTest(tier=tier), TemporaryDirectory() as tmp, \
                    patch.object(planner, "build_index", return_value=self.index), redirect_stdout(io.StringIO()) as out:
                path = Path(tmp) / "output"
                self.assertEqual(planner.main(["plan", "--all", "--tier", tier, "--github-output", str(path)]), 0)
                lines = path.read_text().splitlines()
                manifest = {"tier": tier, "scope": "all", "selected": count, "eligible": count, "registered": registered}
                self.assertEqual(json.loads(next(s[10:] for s in out.getvalue().splitlines() if s.startswith("manifest: "))), manifest)
                self.assertEqual(json.loads(next(s[9:] for s in lines if s.startswith("manifest="))), manifest)
                shards = json.loads(lines[lines.index("matrix<<HARNESS_MATRIX") + 1])["include"]
                self.assertEqual(len({name for shard in shards for name in shard["harnesses"].split(",")}), count)

    def test_bulk_translation_session_and_page_layout_select_host_check(self):
        for source in ("Redesigned/BulkTranslation/BulkSession.m", "Redesigned/BulkTranslation/BulkTracks.m",
                       "Shared/ContextMenu/MenuLayout.m"):
            selected, _, _ = planner.plan(self.index, ["tweak/Sources/" + source], False)
            self.assertIn("Bulk lyrics translation", {entry["name"] for entry in selected}, source)

    def test_local_cover_election_inputs(self):
        for name in ("Kit/SGRAnimatedCovers.m", "Kit/SGRPlayingBarsView.m", "Kit/SGRHeaderClip.m", "Library/LibraryRows.x",
                     "NowPlayingBar/NowPlayingBar.x", "Player/PlayerQueue.m", "Player/PlayerMorph.x"):
            selected, _, _ = planner.plan(self.index, ["tweak/Sources/Redesigned/" + name], False)
            self.assertIn("Local cover election", {entry["name"] for entry in selected}, name)

    def test_logos_runners_require_theos(self):
        for entry in self.index:
            pending = planner.entry_scripts(entry).union(entry.get("builders", ()))
            seen = set()
            while pending:
                script = pending.pop()
                seen.add(script)
                _, invoked, _ = planner.script_calls(script)
                pending.update(invoked - seen)
                if "logos.pl" in (ROOT / script).read_text():
                    self.assertTrue(entry.get("theos"), f"{entry['name']}: {script}")

    def test_head_gestures_simulator_shard_requires_theos(self):
        with patch.dict(os.environ, HEAD_GESTURES_SIM="1"):
            head = planner.find_harness("Head gestures", self.index)
            self.assertEqual(planner.shard_matrix([head]), [
                {"shard": "1/1", "harnesses": "Head gestures", "simulator": True, "theos": True}
            ])

    def test_locale_inputs(self):
        readers = {
            "en": ["SponsorBlock screens", "Update page"],
            "ko": ["Artist hidden releases", "SponsorBlock screens", "Update page"],
            "uk": ["Artist hidden releases", "SponsorBlock screens"],
        }
        for locale in LOCALES:
            path = locale_table(locale)
            with TemporaryDirectory() as tmp, patch.object(planner, "REPO", Path(tmp)):
                file = Path(tmp) / path
                file.parent.mkdir(parents=True)
                for content in ('"new.unrelated" = "value";', '"settings.artist.hidden_releases.title" = "edited";', '"broken'):
                    file.write_text(content)
                    selected, _, _ = planner.plan(self.index, [path], False, base="a" * 40)
                    self.assertCountEqual([entry["name"] for entry in selected], readers.get(locale, ["SponsorBlock screens"]), locale)

    def test_artist_logo_choices_inputs_independently_select_host_check(self):
        groups = {
            "tweak/Sources/Shared/AnimatedArtwork": ["SGArtistLogos.h", "SGArtistLogos.m", "SGArtistLogoMedia.h", "SGArtistLogoMedia.m"],
            "tweak/Sources/Redesigned/Artist": ["ArtistLogoBinding.h", "ArtistLogoBinding.m"],
            "tweak/Sources/App/About": ["AboutSettings.m"],
            "harness/artist-logos": ["check.py", "check.m"],
        }
        for directory, files in groups.items():
            for filename in files:
                path = f"{directory}/{filename}"
                with self.subTest(path=path):
                    selected, _, _ = planner.plan(self.index, [path], False)
                    self.assertIn("Artist logo choices", {entry["name"] for entry in selected})

    def test_artist_logo_editor_inputs_independently_select_its_simulator(self):
        groups = {
            "tweak/Sources/Redesigned/Artist": ["ArtistHeader.x", "ArtistLogoBinding.h", "ArtistLogoBinding.m", "ArtistLogoEditor.m"],
            "tweak/Sources/Redesigned/Kit": ["SGRHeaderInfo.h", "SGRHeaderInfo.m"],
            "tweak/Sources/Shared/AnimatedArtwork": ["SGArtistLogos.h", "SGArtistLogos.m", "SGArtistLogoMedia.h", "SGArtistLogoMedia.m"],
            "harness/artist": ["build.sh", "main.m", "logo-check.h", "logo-editor-fixture.m", "title-check.py"],
        }
        for directory, files in groups.items():
            for filename in files:
                path = f"{directory}/{filename}"
                with self.subTest(path=path):
                    selected, _, _ = planner.plan(self.index, [path], False)
                    self.assertIn("Artist logo editor", {entry["name"] for entry in selected})

    def test_layout_hooks_select_their_catalyst_checks(self):
        for source, name in [
            ("Playlist/PlaylistRows.x", "Playlist chip row"),
            ("Kit/SGRPlayingBarsView.m", "Page playing bars"),
            ("Kit/SGRPlayingBarsView.m", "Queue playing bars"),
            ("Player/PlayerLyricLine.x", "Player lyric preview margin"),
            ("Player/PlayerFooter.x", "Player lyric preview margin"),
        ]:
            with self.subTest(source=source):
                selected, _, _ = planner.plan(self.index, ["tweak/Sources/Redesigned/" + source], False)
                self.assertIn(name, {entry["name"] for entry in selected})

    def test_arrangement_changes_select_all_three_tab_consumers(self):
        selected, _, _ = planner.plan(self.index, ["tweak/Sources/Redesigned/Navbar/NavbarLayout.m"], False)
        self.assertLessEqual({"Tab organizer backup", "Tab organizer editor", "Tab bar rendering"}, {entry["name"] for entry in selected})

    def test_reading_source_does_not_compile_its_imports(self):
        for path, expected in [
            ("tweak/Sources/Redesigned/Lyrics/SGRKaraokeView.m", True),
            ("tweak/Sources/Redesigned/Lyrics/SGRKaraokeView.h", False),
        ]:
            with self.subTest(path=path):
                selected, _, _ = planner.plan(self.index, [path], False)
                self.assertEqual(expected, "Sing model-free" in {entry["name"] for entry in selected})

    def test_clover_host_checks_cover_rust_and_native_inputs(self):
        for path in ("vendor/clover-wgsl/src/lib.rs", "vendor/clover-wgsl/Cargo.lock",
                     "tweak/CloverShaders/Fonts/bungee/OFL.txt",
                     "harness/shader-port/card-cues.c", "harness/shader-port/fixtures/cards/solid.json",
                     "tweak/Sources/Shared/ShaderPort/SGPortCardDrawing.m",
                     "tweak/Sources/Shared/ShaderPort/SGPortRenderer.m", "tweak/Sources/Shared/ShaderPort/Draft.m"):
            with self.subTest(path=path):
                self.assertIn("Clover shaders", planner.selected_for(path, self.index))

    def test_player_python_runner_keeps_its_compiled_inputs(self):
        paths = [
            "tweak/Sources/Redesigned/Player/PlayerMix.x",
            "tweak/Sources/Redesigned/Player/PlayerSettings.m",
            "tweak/Sources/Redesigned/Player/PlayerBackgroundSheet.m",
            "tweak/Sources/Redesigned/Player/PlayerControls.x",
            "tweak/Sources/Redesigned/Player/PlayerQueue.m",
            "tweak/Sources/Redesigned/Player/PlayerArtwork.x",
            "tweak/Sources/Redesigned/Player/PlayerCoverCD.m",
            "tweak/Sources/Shared/AutoMix/AutoMixSettings.m",
        ]
        for path in paths:
            with self.subTest(path=path):
                selected, _, _ = planner.plan(self.index, [path], False)
                self.assertLessEqual(
                    {"Player settings", "Player background sheet", "Player AutoMix UI", "Player CD cover"},
                    {entry["name"] for entry in selected},
                )

    def test_player_catalyst_checks_follow_their_build_inputs(self):
        checks = {
            "Player fluid fragment": ("Kit/SGRFluidGPU.m", "Kit/SGRFluid.m"),
            "Player lyrics scene gate": ("Player/PlayerLyrics.x", "Player/PlayerLyricLine.x",
                                         "Lyrics/LyricsPage.x", "Lyrics/SGRKaraokeView.m"),
            "Player speed label": ("Player/PlayerSpeedLabel.m",),
        }
        for name, sources in checks.items():
            for source in sources:
                with self.subTest(source=source):
                    selected, _, _ = planner.plan(self.index, ["tweak/Sources/Redesigned/" + source], False)
                    self.assertEqual(checks.keys() & {h["name"] for h in selected}, {name})

    def test_include_dir_does_not_pull_unrelated_siblings(self):
        selected, _, _ = planner.plan(self.index, ["tweak/Sources/Redesigned/Kit/SGRBridges.x"], False)
        names = {entry["name"] for entry in selected}
        self.assertNotIn("Explicit badges", names)
        self.assertNotIn("Album cover", names)
        self.assertIn("Player settings", names)

        badge_selected, _, _ = planner.plan(self.index, ["tweak/Sources/Native/Appearance/ExplicitBadge.x"], False)
        self.assertIn("Explicit badges", {entry["name"] for entry in badge_selected})

    def test_shared_harness_dir_isolates_per_harness_files_and_keeps_indirect_deps(self):
        pills, _, _ = planner.plan(self.index, ["harness/player/floating-pills-check.m"], False)
        self.assertEqual([entry["name"] for entry in pills], ["Player floating pills"])

        field, _, _ = planner.plan(self.index, ["tweak/Sources/Redesigned/Kit/SGRField.m"], False)
        field_names = {entry["name"] for entry in field}
        self.assertIn("Player backdrop ink", field_names)
        self.assertIn("Player settings", field_names)
        self.assertNotIn("Player floating pills", field_names)
        self.assertNotIn("Player title notification", field_names)

        fixture, _, _ = planner.plan(
            self.index, ["harness/data-migration/fixtures/Vitrine-listening-history.json"], False,
        )
        fixture_names = {entry["name"] for entry in fixture}
        self.assertIn("Data migration", fixture_names)
        self.assertNotIn("Unavailable clip storage", fixture_names)

        shim, _, _ = planner.plan(self.index, ["harness/sing/shim/Core/SGLog.h"], False)
        self.assertIn("Sing render regressions", {entry["name"] for entry in shim})

        for path, expected in [
            ("tweak/Sources/Redesigned/Player/PlayerVolume.m", "Player volume layout"),
            ("tweak/Sources/Redesigned/Player/PlayerLyricsStage.inc", "Player lyrics layout"),
            ("tweak/Sources/Redesigned/NowPlayingBar/BarTransition.x", "Player lyrics layout"),
            ("tweak/Sources/Redesigned/Artist/ArtistHeader.x", "Artist photo"),
            ("tweak/Sources/Redesigned/Navbar/Navbar.x", "Tab bar rendering"),
            ("tweak/Sources/Shared/AdBlock/AdHubs.x", "Ad block hubs"),
            ("tweak/Sources/Redesigned/Player/PlayerMenu.m", "Podcast chapters menu"),
            ("harness/player/seek-deadline.inc", "Player lyrics layout"),
            ("harness/player/seek-deadline.inc", "Player settings"),
            ("harness/player/seek-deadline.inc", "Player AutoMix UI"),
            ("harness/playlist/build.sh", "Page playing bars"),
        ]:
            with self.subTest(path=path, expected=expected):
                selected, _, _ = planner.plan(self.index, [path], False)
                self.assertIn(expected, {entry["name"] for entry in selected})


class SimulatorLifecycle(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        self.devices = self.home / "devices"
        self.devices.mkdir()
        (self.home / "apps").write_bytes(plistlib.dumps({
            "fixture": {"ApplicationType": "User"}, "system": {"ApplicationType": "System"},
        }))
        for tool, body in [("plutil", "cat"), ("sh", "exit 0"), ("xcrun", """
cd "$HOME/devices"
case "$2" in
    create) echo create >> "$HOME/events"; id=$(mktemp -d "$4-$5.XXXXXX"); echo "$id" ;;
    clone) test -d "$3"; mktemp -d clone.XXXXXX ;;
    list)
        case "$3" in
            -j) if test -f "$HOME/inventory"; then cat "$HOME/inventory"; else echo '{}'; fi ;;
            runtimes) echo '{"runtimes":[{"isAvailable":true,"identifier":"com.apple.CoreSimulator.SimRuntime.iOS-26-5"}]}' ;;
            devices) echo '{"devices":{"ios":[{"name":"iPad Pro 13-inch (M5)","udid":"source"}]}}' ;;
        esac ;;
    bootstatus) mkdir "$3/booted" ;;
    install) test -d "$3/booted" ;;
    listapps) cat "$HOME/apps" ;;
    uninstall) rmdir "$3/$4" ;;
    ui) echo "$5" > "$3/$4" ;;
    delete) mv "$3" "$HOME/"; echo delete >> "$HOME/events" ;;
    *) exit 2 ;;
esac
if [ "$2" = "${INTERRUPT_AT:-}" ]; then
    echo "$3" > "$HOME/interrupted"
    kill "-$INTERRUPT_SIGNAL" "$PPID"
fi
""")]:
            executable = self.home / tool
            executable.write_text("#!/bin/sh\nset -eu\n" + body)
            executable.chmod(0o700)
        env = patch.dict(os.environ, HOME=tmp.name, PATH=tmp.name + os.pathsep + os.environ["PATH"],
                         GITHUB_STEP_SUMMARY="", HARNESS_SIM_POOL="", RETRINE_SIM_CLONE_TEMPLATE="")
        env.start()
        self.addCleanup(env.stop)

    def run_scripts(self, *commands, fail_fast=False):
        entries = [dict(name=str(i), dir="pool", run=command, simulator=True)
                   for i, command in enumerate(commands)]
        with patch.object(planner, "HARNESSES", entries), patch.object(planner, "CRASH_REPORT_WAIT_SECONDS", 0), \
                redirect_stdout(io.StringIO()):
            flags = ["--fail-fast"] if fail_fast else []
            return planner.main(["run", *flags, "--names", *(entry["name"] for entry in entries)])

    def test_reuse_booted_phone_only_after_container_and_ui_reset(self):
        acquire = 'set -e; id=$(python3 harness/sim-pool.py create Test phone ios); cd "$HOME/devices/$id"; '
        self.assertEqual(self.run_scripts(
            acquire + 'mkdir fixture; echo dark > appearance; echo enabled > increase_contrast; '
                      'echo accessibility-extra-extra-extra-large > content_size; echo "$id" > "$HOME/first"',
            acquire + 'test "$id" = "$(cat "$HOME/first")"; test -d booted; test ! -d fixture; '
                      'test "$(cat appearance)" = light; test "$(cat increase_contrast)" = disabled; '
                      'test "$(cat content_size)" = large'), 0)
        self.assertEqual(list(self.devices.iterdir()), [])

    def test_distinct_device_types_and_runtimes(self):
        self.assertEqual(self.run_scripts(
            'mkdir -p "$HARNESS_APP_CACHE" && touch "$HARNESS_APP_CACHE/app" && '
            'python3 harness/sim-pool.py create Test phone ios >> "$HOME/ids"',
            'python3 harness/sim-pool.py create Test tablet ios >> "$HOME/ids"',
            'python3 harness/sim-pool.py create Test tablet newer >> "$HOME/ids" && '
            'test -f "$HARNESS_APP_CACHE/app"'), 0)
        self.assertEqual(len(set((self.home / "ids").read_text().splitlines())), 3)
        self.assertEqual((self.home / "events").read_text().splitlines(), ["create", "delete"] * 3)
        self.assertEqual(list(self.devices.iterdir()), [])

    def test_interrupt_during_eviction_stops_before_replacement(self):
        with patch.dict(os.environ, INTERRUPT_AT="delete", INTERRUPT_SIGNAL="TERM"):
            self.assertEqual(self.run_scripts(
                'python3 harness/sim-pool.py create Test phone ios',
                'python3 harness/sim-pool.py create Test tablet ios'), 143)
        self.assertEqual(list(self.devices.iterdir()), [])
        self.assertEqual(list(self.home.glob("tablet-*")), [])

    def test_simulator_profiles_group_execution_not_summary(self):
        device = "com.apple.CoreSimulator.SimDeviceType.iPhone-16"
        (self.home / "inventory").write_text(json.dumps({
            "runtimes": [{"identifier": "com.apple.CoreSimulator.SimRuntime.iOS-18-1", "version": "18.1",
                          "isAvailable": True, "platform": "iOS", "supportedDeviceTypes": [{"identifier": device}]}],
            "devicetypes": [{"identifier": device, "productFamily": "iPhone"}],
        }))
        names = ["Player settings", "Legacy tab bar", "Player CD cover", "Legacy sheet menus",
                 "Tab organizer editor", "Player lyrics layout"]
        out = io.StringIO()
        with patch.object(planner, "run_harness", return_value=0), \
                patch.object(planner, "harness_locks", return_value=nullcontext()), redirect_stdout(out):
            self.assertEqual(planner.main(["run", "--names", *names]), 0)
        lines = out.getvalue().splitlines()
        order = [line.split(":")[0][4:] for line in lines if ": PASS (" in line]
        self.assertEqual(order, ["Legacy tab bar", "Legacy sheet menus", "Player settings", "Player CD cover",
                                 "Player lyrics layout", "Tab organizer editor"])
        phases = [line.split("HARNESS_DEVICE_PHASE=")[1].split(";")[0] for line in lines if "HARNESS_DEVICE_PHASE=" in line]
        self.assertEqual(phases, ["iphone", "iphone", "ipad", "ipad"])
        self.assertEqual([line.split(" | ")[0][2:] for line in lines if "| PASS |" in line], names)

    def test_mixed_failure_is_not_overwritten_by_second_phase(self):
        out = io.StringIO()
        with patch.object(planner, "run_harness", side_effect=[1, 0]), \
                patch.object(planner, "print_new_crashes"), redirect_stdout(out):
            self.assertEqual(planner.main(["run", "--names", "Tab organizer editor"]), 1)
        self.assertEqual(out.getvalue().count("| Tab organizer editor | FAIL |"), 1)

    def test_resolved_profiles_share_boot_across_runtime_selectors(self):
        phone = "com.apple.CoreSimulator.SimDeviceType.iPhone-16"
        newer = "com.apple.CoreSimulator.SimRuntime.iOS-26-10"
        (self.home / "inventory").write_text(json.dumps({
            "runtimes": [{"identifier": "com.apple.CoreSimulator.SimRuntime.iOS-" + version.replace(".", "-"),
                          "version": version, "isAvailable": available, "platform": "iOS",
                          "supportedDeviceTypes": [{"identifier": device}]}
                         for version, available, device in [("26.1", True, phone), ("26.10", True, phone),
                                                            ("28.0", False, phone), ("27.0", True, "tablet"),
                                                            ("26.9", True, phone)]],
            "devicetypes": [{"identifier": phone, "productFamily": "iPhone"}],
        }))
        profiles = [("Legacy tab bar", ""), ("Artist logo editor", ""),
                    ("Player settings", f"{phone} {newer}"), ("Page playing bars", "")]
        entries = [dict(planner.find_harness(name, planner.HARNESSES),
                        run=f'set -e; id=$(python3 harness/sim-pool.py create Test {profile}); '
                            'mkdir "$HOME/devices/$id/fixture"') for name, profile in profiles]
        out = io.StringIO()
        with patch.object(planner, "HARNESSES", entries), \
                patch.object(planner, "harness_locks", return_value=nullcontext()), redirect_stdout(out):
            self.assertEqual(planner.main(["run", "--names", *(name for name, _ in profiles)]), 0)
        self.assertEqual((self.home / "events").read_text().splitlines(), ["create", "delete"])
        self.assertEqual([line.split(" | ")[0][2:] for line in out.getvalue().splitlines()
                          if "| PASS |" in line], [name for name, _ in profiles])

    def test_fail_fast_releases_failed_simulator_and_skips_next(self):
        self.assertEqual(self.run_scripts(
            'python3 harness/sim-pool.py create Test phone ios && exit 1',
            'touch "$HOME/unexpected"', fail_fast=True), 1)
        self.assertEqual((self.home / "events").read_text().splitlines(), ["create", "delete"])
        self.assertFalse((self.home / "unexpected").exists())

    def test_failed_and_interrupted_runs_delete_owned_devices(self):
        for ending, code in [("exit 1", 1), ("kill -TERM $PPID", 143), ("kill -INT $PPID", 130)]:
            with self.subTest(ending=ending):
                self.assertEqual(self.run_scripts(
                    'python3 harness/sim-pool.py create Test phone ios > "$HOME/id" && ' + ending), code)
                self.assertTrue((self.home / (self.home / "id").read_text().strip() / "booted").is_dir())
                self.assertEqual(list(self.devices.iterdir()), [])

    def test_standalone_owns_device_until_release(self):
        helper = [sys.executable, ROOT / "harness/sim-pool.py"]
        udid = subprocess.check_output([*helper, "create", "Test", "phone", "ios"], text=True).strip()
        self.assertTrue((self.devices / udid / "booted").is_dir())
        subprocess.run([*helper, "release", udid], check=True)
        self.assertEqual(list(self.devices.iterdir()), [])

    def check_standalone_interruptions(self, phase, commands):
        source = self.devices / "source"
        source.mkdir()
        for command in commands:
            for signum in (signal.SIGTERM, signal.SIGINT):
                with self.subTest(command=command, signum=signum):
                    result = subprocess.run([sys.executable, *command], cwd=ROOT, timeout=10,
                                            env=dict(os.environ, INTERRUPT_AT=phase,
                                                     INTERRUPT_SIGNAL=signum.name[3:]))
                    self.assertEqual(result.returncode, 128 + signum)
                    owned = (self.home / "interrupted").read_text().strip()
                    self.assertTrue((self.home / owned / "booted").is_dir())
                    self.assertEqual(list(self.devices.iterdir()), [source])
                    self.assertEqual(list(source.iterdir()), [])

    def test_standalone_helper_interrupt_during_boot_deletes_only_owned_device(self):
        self.check_standalone_interruptions("bootstatus", [
            ["harness/sim-pool.py", "create", "Test", "phone", "ios"],
            ["harness/sim-pool.py", "clone", "Test", "source"],
        ])

    def test_standalone_runner_interrupt_after_acquisition_deletes_only_owned_device(self):
        self.check_standalone_interruptions("install", [
            ["harness/page-zoom/check.py"],
            ["harness/player/ipad-check.py", "--screenshots", str(self.home / "frames")],
        ])


class SimulatorTemplates(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.registry = self.root / "templates"
        self.inventory = {}
        self.runtime_build = "23A1"
        self.xcode_build = "17A1"
        self.failure = self.interrupt = None
        self.fail_deletes = False
        self.sequence = 0
        self.log = io.StringIO()
        for mock in (patch.dict(os.environ, HOME=tmp.name, RETRINE_SIM_TEMPLATE_DIR=str(self.registry),
                                RETRINE_SIM_CLONE_TEMPLATE="1", GITHUB_ACTIONS=""),
                     patch.object(subprocess, "run", self.command),
                     patch.multiple(planner, TEMPLATE_MIN_SECONDS=0, TEMPLATE_IDLE_SECONDS=0)):
            mock.start()
            self.addCleanup(mock.stop)
        self.pool = planner.SimulatorPool(None)
        self.addCleanup(self.pool.clear)

    def command(self, args, **kwargs):
        result = ""
        if args == ["xcodebuild", "-version"]:
            result = f"Xcode 26.0\nBuild version {self.xcode_build}\n"
        elif args == ["ps", "-A", "-o", "pid=,ppid=,%cpu="]:
            result = "12 11 4.0\n13 12 2.0\n14 1 99.0"
        else:
            self.assertEqual(args[:2], ["xcrun", "simctl"])
            op, *params = args[2:]
            if op == "list":
                if params == ["runtimes", "-j"]:
                    result = json.dumps({"runtimes": [{"identifier": "ios", "buildversion": self.runtime_build}]})
                else:
                    self.assertEqual(params, ["devices", "-j"])
                    result = json.dumps({"devices": {"ios": list(self.inventory.values())}})
            elif op in ("create", "clone"):
                self.sequence += 1
                if op == "create":
                    name, model, runtime = params
                    self.assertEqual(runtime, "ios")
                else:
                    source, name = params
                    device = self.inventory[source]
                    self.assertEqual(device["state"], "Shutdown")
                    model = device["deviceTypeIdentifier"]
                result = f"ABCDEFAB-1234-5678-90AB-{self.sequence:012d}"
                data = self.root / "devices" / result / "data"
                data.mkdir(parents=True)
                self.inventory[result] = dict(name=name, deviceTypeIdentifier=model, state="Shutdown",
                                              dataPath=str(data), udid=result)
                if op == "clone":
                    self.assertFalse((Path(device["dataPath"]) / "Library/Caches/locationd/locScoreInfo").exists())
                    (data / "sub").mkdir()
                    (data / "sub/file").write_bytes(self.payload(source))
                    (data / "upper").symlink_to("/external/" + source)
                    (data / "lower").symlink_to("../" + source.lower())
                    if self.failure == "rewrite":
                        self.inventory[result]["dataPath"] = str(data / "missing")
            elif op == "bootstatus":
                udid, flag = params
                self.assertEqual(flag, "-b")
                device = self.inventory[udid]
                self.assertTrue(device["name"].startswith("HarnessTemplate-"))
                device["state"] = "Booted"
                database = Path(device["dataPath"]) / "test.sqlite"
                cache = database.parent / "Library/Caches/locationd/locScoreInfo"
                cache.mkdir(parents=True)
                (cache / "secondary-a").touch()
                connection = sqlite3.connect(database)
                self.addCleanup(connection.close)
                connection.execute("PRAGMA journal_mode=WAL")
                connection.execute("CREATE TABLE fixture (value)")
                self.assertGreater(Path(str(database) + "-wal").stat().st_size, 0)
            elif op == "spawn":
                self.assertEqual(self.inventory[params[0]]["state"], "Booted")
                result = "PID Status Label\n12 0 service"
            elif op == "shutdown":
                self.inventory[params[0]]["state"] = "Shutdown"
            elif op == "delete":
                if self.fail_deletes:
                    raise subprocess.CalledProcessError(1, args)
                del self.inventory[params[0]]
            else:
                self.fail(f"unexpected command {args}")
            if self.interrupt == op:
                os.kill(os.getpid(), signal.SIGTERM if op == "clone" else signal.SIGINT)
            if self.failure == op:
                if kwargs.get("check"):
                    raise subprocess.CalledProcessError(1, args)
                return subprocess.CompletedProcess(args, 1, stdout=result)
        return subprocess.CompletedProcess(args, 0, stdout=result)

    @staticmethod
    def payload(udid):
        return (b"\xff" + udid.encode() + udid.lower().encode() + b"\x00\xff" +
                udid.encode("utf-16le") + udid.lower().encode("utf-16le") + b"\x00")

    def acquire(self, model="phone"):
        with redirect_stdout(io.StringIO()), redirect_stderr(self.log):
            udid, fresh, retained = self.pool.acquire(model, "ios")
        self.assertEqual((fresh, retained), (True, False))
        return udid

    def test_disabled_and_github_actions_create_without_template_access(self):
        for flag, actions in [(None, ""), ("true", ""), ("1", "true")]:
            with self.subTest(flag=flag, actions=actions), patch.dict(os.environ, GITHUB_ACTIONS=actions):
                if flag is None:
                    del os.environ["RETRINE_SIM_CLONE_TEMPLATE"]
                else:
                    os.environ["RETRINE_SIM_CLONE_TEMPLATE"] = flag
                udid = self.acquire()
                self.assertEqual(self.inventory[udid]["name"], f"Harness-{os.getpid()}")
                self.assertFalse(self.registry.exists())
                self.pool.clear()
                self.assertFalse(self.inventory)

    def test_clone_rewrites_every_encoding_and_only_template_survives_clear(self):
        clone = self.acquire()
        data = Path(self.inventory[clone]["dataPath"])
        self.assertEqual((data / "sub/file").read_bytes(), self.payload(clone))
        self.assertEqual(os.readlink(data / "upper"), "/external/" + clone)
        self.assertEqual(os.readlink(data / "lower"), "../" + clone.lower())
        self.pool.clear()
        template, = self.inventory.values()
        self.assertEqual(template["state"], "Shutdown")
        self.assertEqual((Path(template["dataPath"]) / "test.sqlite-wal").stat().st_size, 0)
        (Path(template["dataPath"]) / "Library/Caches/locationd/locScoreInfo").mkdir()
        self.assertNotEqual(self.acquire(), clone)
        self.pool.clear()
        self.assertEqual(list(self.inventory.values()), [template])

    def test_fallback_discards_failed_partial_devices(self):
        for failure in ("bootstatus", "clone", "rewrite"):
            with self.subTest(failure=failure):
                self.failure = failure
                self.log.truncate(0)
                self.log.seek(0)
                stock = self.acquire()
                self.assertIn("falling back to simctl create", self.log.getvalue())
                self.assertFalse((Path(self.inventory[stock]["dataPath"]) / "sub").exists())
                self.pool.clear()
                self.assertEqual(len(self.inventory), int(failure != "bootstatus"))

    def test_location_cleanup_does_not_follow_links(self):
        data = self.root / "data"
        data.mkdir()
        external = self.root / "outside/Caches/locationd/locScoreInfo"
        external.mkdir(parents=True)
        (data / "Library").symlink_to(self.root / "outside")
        planner.checkpoint_template(data)
        self.assertTrue(external.exists())

    def test_clone_failure_logs_operation_path_and_errno(self):
        error = PermissionError(errno.EPERM, "Operation not permitted", "/data/sub/file")
        with patch.object(Path, "read_bytes", side_effect=error):
            self.acquire()
        for detail in ("rewrite_clone", "/data/sub/file", "Errno 1", "falling back to simctl create"):
            self.assertIn(detail, self.log.getvalue())

    def test_checkpoint_oserror_keeps_settled_template_for_reuse(self):
        def fail_checkpoint(data):
            planner.remove_location_cache(data)
            raise PermissionError(errno.EPERM, "Operation not permitted", "/data/database-wal")

        with patch.object(planner, "checkpoint_template", fail_checkpoint):
            self.acquire()
        self.pool.clear()
        template, = self.inventory
        self.acquire()
        self.pool.clear()
        self.assertEqual(list(self.inventory), [template])
        for detail in ("Template checkpoint", "/data/database-wal", "Errno 1"):
            self.assertIn(detail, self.log.getvalue())

    def test_verification_rejects_silently_lost_writes(self):
        original = Path.open

        def lose_write(path, mode="r", *args, **kwargs):
            if mode == "r+b":
                return io.BytesIO()
            return original(path, mode, *args, **kwargs)

        with patch.object(Path, "open", lose_write):
            self.acquire()
        self.assertIn("remaining template UDID", self.log.getvalue())
        self.assertIn("falling back to simctl create", self.log.getvalue())
        self.pool.clear()
        template, = self.inventory.values()
        self.assertTrue(template["name"].startswith("HarnessTemplate-"))

    def test_build_changes_replace_only_matching_profile(self):
        self.acquire("tablet")
        self.pool.clear()
        tablet, = self.inventory
        self.acquire()
        self.pool.clear()
        for field, updated in (("runtime_build", "23A2"), ("xcode_build", "17B1")):
            old, = self.inventory.keys() - {tablet}
            setattr(self, field, updated)
            self.acquire()
            self.pool.clear()
            self.assertNotIn(old, self.inventory)
            self.assertIn(tablet, self.inventory)
            self.assertEqual(len(self.inventory), 2)

    def test_invalid_cached_template_falls_back_then_allows_fresh_template(self):
        for fault in ("missing", "unavailable", "booted", "missing data"):
            with self.subTest(fault=fault):
                self.acquire()
                self.pool.clear()
                template, = self.inventory.values()
                if fault == "missing":
                    del self.inventory[template["udid"]]
                elif fault == "unavailable":
                    template["isAvailable"] = False
                elif fault == "booted":
                    template["state"] = "Booted"
                else:
                    template["dataPath"] = str(self.root / "missing")
                self.log = io.StringIO()
                stock = self.acquire()
                self.assertIn(template["udid"], self.log.getvalue())
                self.assertIn("falling back to simctl create", self.log.getvalue())
                self.assertEqual(list(self.inventory), [stock])
                self.assertFalse((Path(self.inventory[stock]["dataPath"]) / "sub").exists())
                self.pool.clear()
        clone = self.acquire()
        self.assertTrue((Path(self.inventory[clone]["dataPath"]) / "sub/file").is_file())

    def test_stale_delete_failure_keeps_registry_for_next_replacement(self):
        self.acquire()
        self.pool.clear()
        stale, = self.inventory
        self.runtime_build = "23A2"
        self.fail_deletes = True
        stock = self.acquire()
        self.fail_deletes = False
        self.assertIn(stale, self.log.getvalue())
        self.assertIn("falling back to simctl create", self.log.getvalue())
        self.assertEqual(set(self.inventory), {stale, stock})
        self.pool.clear()
        self.acquire()
        self.pool.clear()
        replacement, = self.inventory
        self.assertNotEqual(replacement, stale)

    def test_partial_delete_failure_is_reported_and_retained_until_clear_succeeds(self):
        for failure in ("bootstatus", "rewrite"):
            with self.subTest(failure=failure):
                self.failure = failure
                self.fail_deletes = True
                stock = self.acquire()
                partial, = (udid for udid, device in self.inventory.items()
                            if udid != stock and (failure == "bootstatus" or device["name"].startswith("Harness-")))
                self.assertIn(f"Cannot delete simulator {partial}", self.log.getvalue())
                with self.assertRaises(subprocess.CalledProcessError) as caught:
                    self.pool.clear()
                self.assertIn(partial, caught.exception.cmd)
                self.fail_deletes = False
                self.pool.clear()
                self.assertNotIn(partial, self.inventory)
                self.assertNotIn(stock, self.inventory)

    def test_interrupt_during_creation_or_clone_cleans_partial_device_without_fallback(self):
        for op in ("create", "bootstatus", "shutdown", "clone"):
            with self.subTest(op=op):
                self.interrupt = op
                with self.assertRaises(planner.HarnessInterrupted) as caught:
                    self.acquire()
                self.assertEqual(caught.exception.signum, signal.SIGTERM if op == "clone" else signal.SIGINT)
                self.assertEqual(len(self.inventory), int(op == "clone"))
                self.assertNotIn("falling back", self.log.getvalue())

    def test_settle_waits_for_minimum_and_restarts_idle_interval_at_threshold(self):
        self.inventory["test"] = {"state": "Booted"}
        clock = SimpleNamespace(seconds=0)

        def advance(seconds):
            clock.seconds += seconds

        def command(args, **kwargs):
            result = self.command(args, **kwargs)
            if args[0] == "ps" and clock.seconds == 55:
                result.stdout = "12 11 4.0\n13 12 16.0"
            return result

        with patch.multiple(planner, TEMPLATE_MIN_SECONDS=60, TEMPLATE_IDLE_SECONDS=15), \
                patch.object(subprocess, "run", command), \
                patch.object(planner, "time", SimpleNamespace(monotonic=lambda: clock.seconds, sleep=advance)):
            planner.settle_template("test")
        self.assertEqual(clock.seconds, 71)


class ShardMatrix(unittest.TestCase):
    def test_tier_env_cli_override_and_invalid_values(self):
        entries = [dict(name="Host", dir="a", weight=1, always=False),
                   dict(name="Sim", dir="b", weight=1, always=False, simulator=True)]
        with patch.object(planner, "HARNESSES", entries), patch.object(planner, "build_index", return_value=entries), \
                patch.dict(os.environ, HARNESS_PLAN_TIER="fast"), redirect_stderr(io.StringIO()):
            with redirect_stdout(io.StringIO()) as out:
                self.assertEqual(planner.main(["plan", "--all"]), 0)
            self.assertIn("tier fast: selected 1, deferred 1", out.getvalue())
            os.environ["HARNESS_PLAN_TIER"] = "invalid"
            self.assertEqual(planner.main(["plan", "--all"]), 2)
            with self.assertRaises(SystemExit) as error:
                planner.main(["plan", "--all", "--tier", "invalid"])
            self.assertEqual(error.exception.code, 2)
            with redirect_stdout(io.StringIO()) as out:
                self.assertEqual(planner.main(["plan", "--all", "--tier", "full"]), 0)
            self.assertIn("selected (2 of 2)", out.getvalue())

    def test_full_matrix_balances_across_five_shards(self):
        entries = [dict(name=name, weight=weight, theos=name == "F")
                   for name, weight in zip("ABCDEF", (5, 4, 3, 2, 1, 1))]
        with patch.object(planner, "HARNESSES", entries):
            matrix = planner.shard_matrix(entries)
        self.assertEqual([(s["shard"], s["harnesses"], s["theos"], s["simulator"]) for s in matrix], [
            ("1/5", "A", False, False), ("2/5", "B", False, False), ("3/5", "C", False, False),
            ("4/5", "D", False, False), ("5/5", "E,F", True, False),
        ])

    def test_max_shards_and_simulator_flag(self):
        entries = [
            {"name": "Host", "dir": "host", "run": "true", "weight": 2, "theos": False},
            {"name": "Sim", "dir": "sim", "run": "true", "weight": 10, "theos": True, "simulator": True},
        ]
        with patch.object(planner, "HARNESSES", entries):
            single = planner.shard_matrix(entries, max_shards=1)
            host_only = planner.shard_matrix([entries[0]], max_shards=1)
        self.assertEqual(single, [{"shard": "1/1", "harnesses": "Host,Sim", "theos": True, "simulator": True}])
        self.assertEqual(host_only, [{"shard": "1/1", "harnesses": "Host", "theos": False, "simulator": False}])

    def test_cmd_plan_honors_max_shards_env_and_rejects_invalid(self):
        entries = [
            {"name": "A", "dir": "a", "run": "a", "weight": 2, "always": False, "deps": ()},
            {"name": "B", "dir": "b", "run": "b", "weight": 2, "always": False, "deps": (), "simulator": True},
        ]
        with patch.object(planner, "HARNESSES", entries), patch.object(planner, "build_index", return_value=entries):
            with patch.dict(planner.os.environ, {"HARNESS_MAX_SHARDS": "1"}):
                buf = io.StringIO()
                with redirect_stdout(buf):
                    rc = planner.cmd_plan(SimpleNamespace(all=True, changed_from=None, github_output=None, max_shards=None))
                self.assertEqual(rc, 0)
                self.assertIn('"shard":"1/1"', buf.getvalue())
                self.assertIn('"simulator":true', buf.getvalue())
            for bad in ("0", "-2", "abc"):
                with self.subTest(bad=bad), patch.dict(planner.os.environ, {"HARNESS_MAX_SHARDS": bad}):
                    err = io.StringIO()
                    with patch.object(planner.sys, "stderr", err):
                        rc = planner.cmd_plan(SimpleNamespace(all=True, changed_from=None, github_output=None, max_shards=None))
                    self.assertEqual(rc, 2)

    def test_all_simulator_harnesses_have_calibrated_weights(self):
        unweighted = [h["name"] for h in planner.HARNESSES
                      if h.get("simulator") is True and h.get("weight", 0) < 8]
        self.assertEqual(unweighted, [])


class HarnessEnvironment(unittest.TestCase):
    def test_sdk_lookup_failure_stops_sequential_and_parallel_runs(self):
        entries = [dict(name=name, dir=name, run="true") for name in ("Alpha", "Beta")]
        with patch.object(sys, "platform", "darwin"), TemporaryDirectory() as tmp:
            xcrun = Path(tmp) / "xcrun"
            xcrun.write_text("#!/bin/sh\nexit 7\n")
            xcrun.chmod(0o700)
            for jobs in ("1", "2"):
                err = io.StringIO()
                with self.subTest(jobs=jobs), patch.object(planner, "HARNESSES", entries), \
                        patch.dict(os.environ, PATH=tmp + os.pathsep + os.environ["PATH"], HOME=tmp), \
                        redirect_stdout(io.StringIO()), redirect_stderr(err):
                    self.assertEqual(planner.main(["run", "-j", jobs, "--names", "Alpha", "Beta"]), 2)
                    self.assertIn("xcrun", err.getvalue())
                    self.assertIn("exit status 7", err.getvalue())

    def test_only_host_commands_use_xcode_macos_sdk(self):
        with patch.object(sys, "platform", "darwin"), TemporaryDirectory() as tmp:
            xcrun = Path(tmp) / "xcrun"
            xcrun.write_text('#!/bin/sh\n[ "$*" = "--sdk macosx --show-sdk-path" ] && echo /Xcode/MacOSX.sdk\n')
            xcrun.chmod(0o700)
            with patch.dict(os.environ, PATH=tmp + os.pathsep + os.environ["PATH"], SDKROOT="/caller.sdk"):
                self.assertEqual(planner.run_harness('test "$SDKROOT" = /Xcode/MacOSX.sdk'), 0)
                with planner.simulator_pool() as pool:
                    self.assertEqual(planner.run_harness('test "$SDKROOT" = /caller.sdk', pool=pool), 0)


class AppBuildCache(unittest.TestCase):
    def test_simulator_pool_exports_and_cleans_app_cache(self):
        captured = {}
        with planner.simulator_pool() as pool:
            cache_dir = pool.app_cache
            self.assertIsNotNone(cache_dir)
            with planner.tempfile.TemporaryFile() as out:
                rc = planner.run_harness('printf "%s" "$HARNESS_APP_CACHE"', output=out, pool=pool)
                self.assertEqual(rc, 0)
                out.seek(0)
                captured["env"] = out.read().decode()
            self.assertEqual(captured["env"], str(cache_dir))
            cache_dir.mkdir(parents=True, exist_ok=True)
            (cache_dir / "marker").write_text("ok")
        self.assertFalse(Path(captured["env"]).exists())

    def test_app_build_scripts_reuse_cache_and_bypass_on_overrides(self):
        cases = [
            ("harness/player/build.sh", "PlayerHarness.app", "OUT", {"SRC": "/nonexistent-src"}),
            ("harness/player/build.sh", "PlayerHarness.app", "OUT", {"PLAYER_MAIN": "/nonexistent-main.m"}),
            ("harness/player/build.sh", "PlayerHarness.app", "OUT", {"SG_DRIVER": "0"}),
            ("harness/album/build.sh", "AlbumHarness.app", "HARNESS_BUILD_DIR", {"HARNESS_SRC": "/nonexistent-src"}),
            ("harness/playlist/build.sh", "PlaylistHarness.app", "HARNESS_BUILD_DIR", {"HARNESS_SRC": "/nonexistent-src"}),
            ("harness/tabbar/build.sh", "TabBarHarness.app", "OUT", {"SRC": "/nonexistent-src"}),
            ("harness/tabbar/build.sh", "TabBarHarness.app", "OUT", {"HARNESS_COMPOSED": "1"}),
            ("harness/tabbar/build.sh", "TabBarHarness.app", "OUT", {"HARNESS_LEGACY": "1"}),
            ("harness/artist/build.sh", "ArtistHarness.app", "HARNESS_BUILD_DIR", {"HARNESS_HEADER_SOURCE": "/nonexistent.x"}),
        ]
        for script, app_name, out_var, override_env in cases:
            with self.subTest(script=script, override=override_env), TemporaryDirectory() as tmp:
                cache = Path(tmp) / "cache"
                cached_app = cache / ("TabBarHarness-0-0.app" if app_name == "TabBarHarness.app" else app_name)
                cached_app.mkdir(parents=True)
                (cached_app / "marker.txt").write_text("cached-binary")
                out_dir = Path(tmp) / "out"
                env = {
                    "PATH": os.environ.get("PATH", "/usr/bin:/bin"),
                    "HARNESS_APP_CACHE": str(cache),
                    out_var: str(out_dir),
                }
                hit = subprocess.run(["sh", str(planner.REPO / script)], env=env,
                                     capture_output=True, text=True, check=False)
                self.assertEqual(hit.returncode, 0, hit.stderr)
                self.assertIn("cached ", hit.stdout)
                self.assertEqual((out_dir / app_name / "marker.txt").read_text(), "cached-binary")

                # Override env must bypass the cache and attempt a real build (which fails cleanly
                # because the fake override/THEOS path does not exist).
                bypass_out = Path(tmp) / "bypass"
                bypass_env = dict(env, **override_env)
                bypass_env[out_var] = str(bypass_out)
                bypass_env["THEOS"] = str(Path(tmp) / "missing-theos")
                miss = subprocess.run(["sh", str(planner.REPO / script)], env=bypass_env,
                                      capture_output=True, text=True, check=False)
                self.assertNotEqual(miss.returncode, 0)
                self.assertNotIn("cached ", miss.stdout)


class ParallelExecution(unittest.TestCase):
    def test_termination_handles_eperm_after_leader_exits(self):
        killpg = os.killpg
        denied = {signal.SIGTERM, signal.SIGKILL}

        def transient_denial(group, signum):
            if signum == 0 or signum in denied:
                denied.discard(signum)
                raise PermissionError(errno.EPERM, "group exiting")
            killpg(group, signum)

        with subprocess.Popen(["/bin/bash", "-c", 'trap "" TERM; sleep 30 & echo ready'],
                              start_new_session=True, stdout=subprocess.PIPE, text=True) as leader:
            try:
                self.assertEqual(leader.stdout.readline(), "ready\n")
                leader.wait(timeout=5)
                with patch.object(os, "killpg", transient_denial):
                    planner.terminate_harness(leader)
                # The grandchild holds the pipe until exit, even after the leader is gone.
                self.assertTrue(select.select([leader.stdout], [], [], 0)[0])
                self.assertEqual(leader.stdout.read(), "")
            finally:
                if not select.select([leader.stdout], [], [], 0)[0]:
                    planner.terminate_harness(leader)

    def test_inaccessible_live_group_fails_at_cleanup_deadline(self):
        with subprocess.Popen(["sleep", "30"], start_new_session=True) as leader:
            try:
                with patch.object(os, "killpg", side_effect=PermissionError(errno.EPERM, "inaccessible")), \
                        patch.object(planner, "HARNESS_TERMINATION_GRACE_SECONDS", 0), \
                        self.assertRaisesRegex(OSError, "still active"):
                    planner.terminate_harness(leader)
            finally:
                leader.kill()

    def test_fail_fast_stops_hosts_and_simulators_and_summarizes_in_input_order(self):
        for jobs in (1, 2):
            with self.subTest(jobs=jobs), TemporaryDirectory() as home:
                summary = Path(home) / "summary"
                entries = [
                    dict(name="Fail", dir="first", run="exit 1"),
                    dict(name="Sim", dir="sim", run='touch "$HOME/unexpected"', simulator=True),
                    dict(name="Later", dir="first", run='touch "$HOME/unexpected"'),
                ]
                if jobs == 2:
                    os.mkfifo(Path(home) / "ready")
                    entries[0]["run"] = 'read -t 10 ready <>"$HOME/ready" && exit 1'
                    entries.append(dict(name="Sibling", dir="second", run=(
                        'sleep 30 & echo "$$ $!" > "$HOME/pids"; echo ready > "$HOME/ready"; wait')))
                out = io.StringIO()
                with patch.dict(os.environ, HOME=home, GITHUB_STEP_SUMMARY=str(summary)), \
                        patch.object(planner, "HARNESSES", entries), redirect_stdout(out):
                    self.assertEqual(planner.main(["run", "--fail-fast", "-j", str(jobs), "--names",
                                                   *(h["name"] for h in entries)]), 1)
                self.assertFalse((Path(home) / "unexpected").exists())
                expected = ["| Fail | FAIL", "| Sim | SKIPPED", "| Later | SKIPPED"]
                if jobs == 2:
                    expected.append("| Sibling | SKIPPED")
                    for pid in (Path(home) / "pids").read_text().split():
                        with self.assertRaises(ProcessLookupError):
                            os.kill(int(pid), 0)
                for text in (out.getvalue(), summary.read_text()):
                    self.assertEqual([line.rsplit(" | ", 1)[0] for line in text.splitlines()
                                      if line.startswith("| ")][2:], expected)

    def test_external_interrupt_is_not_fail_fast(self):
        entries = [dict(name="Interrupt", dir="first", run="kill -INT $PPID"),
                   dict(name="Later", dir="first", run="true")]
        with patch.object(planner, "HARNESSES", entries), redirect_stdout(io.StringIO()), \
                redirect_stderr(io.StringIO()):
            self.assertEqual(planner.main(["run", "--fail-fast", "-j", "2", "--names", "Interrupt,Later"]), 130)

    def test_parallel_host_harnesses_overlap_and_preserve_summary_and_blocks(self):
        entries = [
            {"name": "Alpha", "dir": "alpha-unique", "run": "alpha"},
            {"name": "Beta", "dir": "beta-unique", "run": "beta"},
        ]
        barrier = threading.Barrier(2, timeout=5)

        def fake_run(command, *, output=None, cancel_event=None):
            barrier.wait()
            if output is not None:
                output.write(f"line1-{command}\nline2-{command}\n".encode())
            return 0 if command == "alpha" else 1

        with TemporaryDirectory() as tmp:
            summary = Path(tmp) / "summary.md"
            reports = Path(tmp) / "Library/Logs/DiagnosticReports"
            reports.mkdir(parents=True)
            out = io.StringIO()
            with patch.dict(planner.os.environ, HOME=tmp, GITHUB_STEP_SUMMARY=str(summary)), \
                    patch.object(planner, "HARNESSES", entries), \
                    patch.object(planner, "build_index", side_effect=AssertionError("must not call build_index")), \
                    patch.object(planner, "check_preference_lock_coverage"), \
                    patch.object(planner, "harness_locks", return_value=nullcontext()), \
                    patch.object(planner, "run_harness", side_effect=fake_run), redirect_stdout(out):
                rc = planner.cmd_run(SimpleNamespace(names=["Alpha,Beta"], shard="1/2", jobs=2))
        self.assertEqual(rc, 1)
        text = out.getvalue()
        # Each harness's buffered lines appear contiguously between its own header and footer.
        self.assertIn("=== Alpha: alpha\nline1-alpha\nline2-alpha\n=== Alpha: PASS", text)
        self.assertIn("=== Beta: beta\nline1-beta\nline2-beta\n=== Beta: FAIL", text)
        # Summary preserves original chosen order: Alpha before Beta.
        alpha_row = text.index("| Alpha | PASS |")
        beta_row = text.index("| Beta | FAIL |")
        self.assertLess(alpha_row, beta_row)

    def test_longest_ready_host_runs_first(self):
        entries = [dict(name=name, run=name, dir="same", weight=weight)
                   for name, weight in (("Short", 1), ("Long", 10), ("Medium", 5))]
        with patch.object(planner, "HARNESSES", entries), patch.object(planner, "run_harness", return_value=0), \
                redirect_stdout(io.StringIO()) as out:
            self.assertEqual(planner.main(["run", "-j", "2", "--names", "Short,Long,Medium"]), 0)
        self.assertEqual([line.split(":")[0][4:] for line in out.getvalue().splitlines() if ": PASS (" in line],
                         ["Long", "Medium", "Short"])

    def test_parallel_host_harnesses_never_overlap_shared_locks(self):
        # Same directory (dir-same) and cross-directory shared preference domain (prefs + update -> prefs-check).
        entries = [
            {"name": "Same1", "dir": "same-dir", "run": "same1"},
            {"name": "Same2", "dir": "same-dir", "run": "same2"},
            {"name": "PrefA", "dir": "prefs", "run": "sh harness/prefs/check.sh"},
            {"name": "PrefB", "dir": "update", "run": "sh harness/update/offline-check.sh"},
        ]
        lock = threading.Lock()
        active_by_cmd = set()
        overlaps = []

        def fake_run(command, *, output=None, cancel_event=None):
            with lock:
                for other in active_by_cmd:
                    overlaps.append(tuple(sorted((command, other))))
                active_by_cmd.add(command)
            time.sleep(0.08)
            with lock:
                active_by_cmd.remove(command)
            return 0

        with TemporaryDirectory() as tmp:
            reports = Path(tmp) / "Library/Logs/DiagnosticReports"
            reports.mkdir(parents=True)
            with patch.dict(planner.os.environ, HOME=tmp, GITHUB_STEP_SUMMARY=""), \
                    patch.object(planner, "HARNESSES", entries), \
                    patch.object(planner, "check_preference_lock_coverage"), \
                    patch.object(planner, "harness_locks", return_value=nullcontext()), \
                    patch.object(planner, "run_harness", side_effect=fake_run), redirect_stdout(io.StringIO()):
                rc = planner.cmd_run(SimpleNamespace(names=["Same1,Same2,PrefA,PrefB"], shard="unit", jobs=4))
        self.assertEqual(rc, 0)
        self.assertNotIn(("same1", "same2"), overlaps)
        self.assertNotIn(("sh harness/prefs/check.sh", "sh harness/update/offline-check.sh"), overlaps)
        # Non-conflicting pairs (same-dir vs prefs/update) should overlap.
        self.assertTrue(any(pair[0].startswith("same") and pair[1].startswith("sh harness/") for pair in overlaps))

    def test_simulator_harnesses_never_overlap_host_or_each_other(self):
        entries = [
            {"name": "Host1", "dir": "h1", "run": "h1"},
            {"name": "Sim1", "dir": "s1", "run": "s1", "simulator": True},
            {"name": "Host2", "dir": "h2", "run": "h2"},
            {"name": "Sim2", "dir": "s2", "run": "s2", "simulator": True},
        ]
        lock = threading.Lock()
        active = set()
        sim_overlaps = []

        def fake_run(command, *, output=None, cancel_event=None, pool=None):
            with lock:
                if command.startswith("s") or any(a.startswith("s") for a in active):
                    if active:
                        sim_overlaps.append((command, set(active)))
                active.add(command)
            time.sleep(0.05)
            with lock:
                active.remove(command)
            return 0

        with TemporaryDirectory() as tmp:
            reports = Path(tmp) / "Library/Logs/DiagnosticReports"
            reports.mkdir(parents=True)
            with patch.dict(planner.os.environ, HOME=tmp, GITHUB_STEP_SUMMARY=""), \
                    patch.object(planner, "HARNESSES", entries), \
                    patch.object(planner, "check_preference_lock_coverage"), \
                    patch.object(planner, "harness_locks", return_value=nullcontext()), \
                    patch.object(planner, "run_harness", side_effect=fake_run), redirect_stdout(io.StringIO()):
                with patch.object(subprocess, "check_output", return_value=b"{}"):
                    rc = planner.cmd_run(SimpleNamespace(names=["Host1,Sim1,Host2,Sim2"], shard="unit", jobs=4))
        self.assertEqual(rc, 0)
        self.assertEqual(sim_overlaps, [])

    def test_parallel_sigterm_terminates_all_child_process_groups(self):
        with TemporaryDirectory() as tmp:
            pid_file = Path(tmp) / "pids.txt"
            driver = (
                "import importlib.util, sys\n"
                "from pathlib import Path\n"
                "from types import SimpleNamespace\n"
                f"spec = importlib.util.spec_from_file_location('hp', {str(ROOT / 'scripts/harness-plan.py')!r})\n"
                "hp = importlib.util.module_from_spec(spec)\n"
                "spec.loader.exec_module(hp)\n"
                f"cmd = 'sleep 30 & echo $! >> {str(pid_file)}; wait'\n"
                "hp.HARNESSES[:] = [\n"
                "  {'name': 'SleepA', 'dir': 'sig-a', 'run': cmd},\n"
                "  {'name': 'SleepB', 'dir': 'sig-b', 'run': cmd},\n"
                "]\n"
                "hp.check_preference_lock_coverage = lambda: None\n"
                "hp.receipt_snapshots = lambda harnesses: {}\n"
                "sys.exit(hp.cmd_run(SimpleNamespace(names=['SleepA,SleepB'], shard='sig', jobs=2)))\n"
            )
            env = dict(os.environ, HOME=tmp, GITHUB_STEP_SUMMARY="")
            proc = subprocess.Popen([sys.executable, "-c", driver], env=env,
                                    stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
            deadline = time.monotonic() + 5.0
            pids = []
            while time.monotonic() < deadline:
                if pid_file.exists():
                    lines = [line.strip() for line in pid_file.read_text().splitlines() if line.strip()]
                    if len(lines) >= 2:
                        pids = [int(p) for p in lines]
                        break
                time.sleep(0.05)
            self.assertEqual(len(pids), 2, "expected both child process groups to start")
            proc.send_signal(signal.SIGTERM)
            _, stderr = proc.communicate(timeout=10)
            self.assertEqual(proc.returncode, 128 + signal.SIGTERM)
            self.assertIn("SIGTERM", stderr)
            for pid in pids:
                with self.assertRaises(ProcessLookupError):
                    os.kill(pid, 0)

    def test_parallel_host_failure_does_not_claim_other_harness_crash_report(self):
        cases = [
            (
                "attributed",
                "crash-a-bin-2026-12-09.ips",
                {"procName": "crash-a-bin", "procPath": "/tmp/harness/crash-a/build/crash-a-bin"},
                "crash-a-bin",
                True,
            ),
            (
                "unattributed",
                "UnknownHelper-2026-12-09.ips",
                {"procName": "UnknownHelper"},
                "UnknownHelper",
                False,
            ),
        ]
        entries = [
            {"name": "CrashA", "dir": "crash-a", "run": "harness/crash-a/build/crash-a-bin"},
            {"name": "FailB", "dir": "fail-b", "run": "harness/fail-b/build/fail-b-bin"},
        ]
        for label, filename, payload, proc_name, expect_under_crasha in cases:
            with self.subTest(case=label), TemporaryDirectory() as tmp:
                reports = Path(tmp) / "Library/Logs/DiagnosticReports"
                reports.mkdir(parents=True)
                started = threading.Barrier(2, timeout=5)
                crash_written = threading.Event()
                failb_done = threading.Event()

                def fake_run(command, *, output=None, cancel_event=None):
                    started.wait()
                    if "crash-a" in command:
                        (reports / filename).write_text('{"bug_type":"309"}\n' + json.dumps(payload))
                        crash_written.set()
                        # Keep CrashA running until FailB finishes so FailB scans while the report is unclaimed.
                        failb_done.wait(timeout=5)
                        return 134
                    crash_written.wait(timeout=5)
                    return 1

                class NotifyBuffer(io.StringIO):
                    def write(self, s):
                        n = super().write(s)
                        if "=== FailB: FAIL" in self.getvalue():
                            failb_done.set()
                        return n

                out = NotifyBuffer()
                with patch.dict(planner.os.environ, HOME=tmp, GITHUB_STEP_SUMMARY=""), \
                        patch.object(planner, "HARNESSES", entries), \
                        patch.object(planner, "check_preference_lock_coverage"), \
                        patch.object(planner, "harness_locks", return_value=nullcontext()), \
                        patch.object(planner, "run_harness", side_effect=fake_run), \
                        patch.object(planner, "CRASH_REPORT_WAIT_SECONDS", 0.1), \
                        patch.object(planner, "CRASH_REPORT_QUIET_SECONDS", 0.02), \
                        patch.object(planner, "CRASH_REPORT_POLL_SECONDS", 0.01), \
                        redirect_stdout(out):
                    rc = planner.cmd_run(SimpleNamespace(names=["CrashA,FailB"], shard="unit", jobs=2))

                self.assertEqual(rc, 1)
                text = out.getvalue()
                self.assertEqual(text.count(f"Process: {proc_name}"), 1, text)
                failb_block = text.split("=== FailB: ", 1)[1].split("=== FailB: FAIL", 1)[0]
                self.assertNotIn("Crash report", failb_block)
                self.assertNotIn(proc_name, failb_block)
                crasha_block = text.split("=== CrashA: ", 1)[1].split("=== CrashA: FAIL", 1)[0]
                if expect_under_crasha:
                    self.assertIn(f"Process: {proc_name}", crasha_block)
                    self.assertNotIn("=== Unattributed crash reports:", text)
                else:
                    self.assertNotIn(proc_name, crasha_block)
                    self.assertIn("=== Unattributed crash reports:", text)

    def test_parallel_host_crash_prefers_harness_dir_over_shared_check_basename(self):
        entries = [
            {"name": "Preferences and counters", "dir": "prefs", "run": "sh harness/prefs/check.sh"},
            {"name": "Lyrics translation and AI", "dir": "lyrics-translation",
             "run": "sh harness/lyrics-translation/build.sh && harness/lyrics-translation/build/check --auto-retry-only"},
        ]
        with TemporaryDirectory() as tmp:
            reports = Path(tmp) / "Library/Logs/DiagnosticReports"
            reports.mkdir(parents=True)
            started = threading.Barrier(2, timeout=5)

            def fake_run(command, *, output=None, cancel_event=None):
                started.wait()
                if "harness/prefs/" in command:
                    payload = {"procName": "check", "procPath": "/tmp/repo/harness/prefs/build/check"}
                    (reports / "check-2026-12-09.ips").write_text('{"bug_type":"309"}\n' + json.dumps(payload))
                    return 134
                return 0

            out = io.StringIO()
            with patch.dict(planner.os.environ, HOME=tmp, GITHUB_STEP_SUMMARY=""), \
                    patch.object(planner, "HARNESSES", entries), \
                    patch.object(planner, "SHARED_PREFERENCE_DOMAINS", {}), \
                    patch.object(planner, "check_preference_lock_coverage"), \
                    patch.object(planner, "harness_locks", return_value=nullcontext()), \
                    patch.object(planner, "run_harness", side_effect=fake_run), \
                    patch.object(planner, "CRASH_REPORT_WAIT_SECONDS", 0.1), \
                    patch.object(planner, "CRASH_REPORT_QUIET_SECONDS", 0.02), \
                    patch.object(planner, "CRASH_REPORT_POLL_SECONDS", 0.01), \
                    redirect_stdout(out):
                rc = planner.cmd_run(SimpleNamespace(
                    names=["Preferences and counters,Lyrics translation and AI"], shard="unit", jobs=2,
                ))

        self.assertEqual(rc, 1)
        text = out.getvalue()
        self.assertEqual(text.count("Process: check"), 1, text)
        prefs_block = text.split("=== Preferences and counters: ", 1)[1].split("=== Preferences and counters: FAIL", 1)[0]
        lyrics_block = text.split("=== Lyrics translation and AI: ", 1)[1].split("=== Lyrics translation and AI: PASS", 1)[0]
        self.assertIn("Process: check", prefs_block)
        self.assertNotIn("Crash report", lyrics_block)
        self.assertNotIn("=== Unattributed crash reports:", text)

    def test_parallel_host_crash_without_birthtime_survives_coarse_mtime_lag(self):
        entries = [
            {"name": "CrashA", "dir": "crash-a", "run": "harness/crash-a/build/crash-a-bin"},
            {"name": "FailB", "dir": "fail-b", "run": "harness/fail-b/build/fail-b-bin"},
        ]
        with TemporaryDirectory() as tmp:
            reports = Path(tmp) / "Library/Logs/DiagnosticReports"
            reports.mkdir(parents=True)
            preexisting = reports / "BeforeRun-2026-12-09.ips"
            preexisting.write_text('{"bug_type":"309"}\n' + json.dumps({"procName": "BeforeRun"}))
            started = threading.Barrier(2, timeout=5)

            batch_started = 1_700_000_000.000
            worker_started = 1_700_000_000.004
            clock_ticks = iter((batch_started,))

            def fake_run(command, *, output=None, cancel_event=None):
                started.wait()
                if "crash-a" in command:
                    with preexisting.open("a") as f:
                        f.write("\n")
                    report = reports / "crash-a-bin-2026-12-09.ips"
                    payload = {"procName": "crash-a-bin", "procPath": "/tmp/harness/crash-a/build/crash-a-bin"}
                    report.write_text('{"bug_type":"309"}\n' + json.dumps(payload))
                    os.utime(report, (batch_started, batch_started))
                    return 134
                return 1

            real_lstat = Path.lstat

            def lstat_without_birthtime(path):
                st = real_lstat(path)
                if path.suffix == ".ips":
                    return SimpleNamespace(st_mode=st.st_mode, st_mtime=st.st_mtime)
                return st

            out = io.StringIO()
            with patch.dict(planner.os.environ, HOME=tmp, GITHUB_STEP_SUMMARY=""), \
                    patch.object(planner, "HARNESSES", entries), \
                    patch.object(planner, "check_preference_lock_coverage"), \
                    patch.object(planner, "harness_locks", return_value=nullcontext()), \
                    patch.object(planner, "run_harness", side_effect=fake_run), \
                    patch.object(planner.time, "time", side_effect=lambda: next(clock_ticks, worker_started)), \
                    patch.object(Path, "lstat", lstat_without_birthtime), \
                    patch.object(planner, "CRASH_REPORT_WAIT_SECONDS", 0.1), \
                    patch.object(planner, "CRASH_REPORT_QUIET_SECONDS", 0.02), \
                    patch.object(planner, "CRASH_REPORT_POLL_SECONDS", 0.01), \
                    redirect_stdout(out):
                rc = planner.cmd_run(SimpleNamespace(names=["CrashA,FailB"], shard="unit", jobs=2))

        self.assertEqual(rc, 1)
        text = out.getvalue()
        crasha_block = text.split("=== CrashA: ", 1)[1].split("=== CrashA: FAIL", 1)[0]
        self.assertIn("Process: crash-a-bin", crasha_block)
        self.assertNotIn("BeforeRun", text)
        self.assertNotIn("=== Unattributed crash reports:", text)


class GlobalSelection(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        root = Path(tmp.name)
        self.entries = [{"name": n, "dir": n, "run": n} for n in ("A", "B", "C")]
        self.index = [dict(h, always=False, deps=set(), weight=1) for h in self.entries]
        for key, value in (("REPO", root), ("HARNESSES", self.entries)):
            override = patch.object(planner, key, value)
            override.start()
            self.addCleanup(override.stop)
        for path in (planner.PLANNER_PATH, "harness/B/input", ".github/workflows/release.yml",
                     ".github/workflows/harness.yml", ".github/actions/test/action.yml"):
            (root / path).parent.mkdir(parents=True, exist_ok=True)
            (root / path).touch()
        self.source = root / planner.PLANNER_PATH
        self.source.write_bytes(self.registry(self.entries))

    def registry(self, entries):
        return ("HARNESSES = %r\n" % entries).encode()

    def selection(self, *paths):
        selected, _, reasons = planner.plan(self.index, list(paths), False)
        return [entry["name"] for entry in selected], " ".join(reasons)

    def with_base(self, old, *paths):
        with patch.object(planner, "read_base_planner", return_value=old):
            return self.selection(planner.PLANNER_PATH, *paths)

    def test_new_entry_and_path_selection(self):
        names, reason = self.with_base(self.registry(self.entries[1:]), "harness/B/input")
        self.assertEqual(names, ["A", "B"])
        self.assertIn("selects: A", reason)

    def test_entry_edits(self):
        for field, value in (("run", "other"), ("weight", 4), ("theos", True)):
            with self.subTest(field=field):
                old = [dict(self.entries[0], **{field: value}), *self.entries[1:]]
                self.assertEqual(self.with_base(self.registry(old))[0], ["A"])

    def test_removal(self):
        old = self.registry([*self.entries, {"name": "removed"}])
        self.assertEqual(self.with_base(old)[0], [])

    def test_reordered_common_entries_run_all(self):
        names, reason = self.with_base(self.registry(self.entries[::-1]))
        self.assertEqual(names, ["A", "B", "C"])
        self.assertIn("relative order", reason)

    def test_runtime_entry_derived_from_literal_runs_all(self):
        # C exists in the running registry but is derived rather than literal.
        derive = b"HARNESSES.append(dict(HARNESSES[0], name='C', dir='C'))\n"
        self.source.write_bytes(self.registry(self.entries[:2]) + derive)
        planner.HARNESSES[2]["run"] = "A"
        old = [dict(self.entries[0], run="old"), self.entries[1]]
        names, reason = self.with_base(self.registry(old) + derive)
        self.assertEqual(names, ["A", "B", "C"])
        self.assertIn("runtime HARNESSES", reason)

    def test_unsafe_comparison_on_either_side(self):
        valid = self.source.read_bytes()
        for bad in (valid.rstrip() + b"  # outside\n", b"HARNESSES = [entry()]\n",
                    b"HARNESSES = [{'name':'A', 'extra':set()}]\n",
                    self.registry(self.entries * 2), b"HARNESSES = ["):
            for old, new in ((bad, valid), (valid, bad)):
                with self.subTest(old=old, new=new):
                    self.source.write_bytes(new)
                    names, reason = self.with_base(old)
                    self.assertEqual(names, ["A", "B", "C"])
                    self.assertIn("run all:", reason)

    def test_missing_invalid_or_unreadable_base(self):
        for base in ("", "HEAD~1", "0" * 40):
            with self.subTest(base=base), patch.dict(planner.os.environ, HARNESS_PLAN_BASE=base):
                names, reason = self.selection(planner.PLANNER_PATH)
                self.assertEqual(names, ["A", "B", "C"])
                self.assertIn("run all:", reason)

    def test_github_paths(self):
        unrelated = ".github/workflows/release.yml"
        self.assertEqual(self.selection(unrelated)[0], [])
        self.index[1]["deps"].add(unrelated)
        self.assertEqual(self.selection(unrelated)[0], ["B"])
        for path in (".github/workflows/harness.yml", ".github/actions/test/action.yml"):
            self.assertEqual(self.selection(path)[0], ["A", "B", "C"])


class PreferenceLockCoverage(unittest.TestCase):
    def test_bare_check_isolated_from_bundled_and_distinct_outputs(self):
        def locks(name):
            return set(planner.harness_lock_resources(planner.find_harness(name, planner.HARNESSES)))
        for name in ("Local file Find Info", "Ad block hubs", "Player repeat transitions", "Update offline"):
            self.assertIn("prefs-check", locks(name), name)
        self.assertTrue(locks("Queue playing bars").isdisjoint(locks("Lyrics state and concurrent walk")))
        self.assertNotIn("prefs-check", locks("Queue playing bars"))
        self.assertNotIn("prefs-check", locks("Lyrics state and concurrent walk"))
        self.assertIn("prefs-state-check", locks("Lyrics state and concurrent walk") & locks("Moving artwork"))

    def test_repository_scripts_satisfy_preference_lock_audit(self):
        planner.check_preference_lock_coverage()


class RegistryLiteral(unittest.TestCase):
    def test_registry_change_can_be_isolated(self):
        source = (ROOT / planner.PLANNER_PATH).read_bytes()
        self.assertEqual(planner.changed_registry_entries(source, source), [])


if __name__ == "__main__":
    unittest.main()
