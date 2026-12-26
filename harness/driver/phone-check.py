"""Offline CLI privacy checks; only synthetic credentials and mocked HTTP."""
import contextlib
from http.server import BaseHTTPRequestHandler, HTTPServer
import importlib.util
import io
import json
import os
from pathlib import Path
import socket
import struct
import threading
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("phone", Path(__file__).resolve().parents[2] / "scripts/phone.py")
phone = importlib.util.module_from_spec(spec)
with patch.dict(os.environ, {}, clear=True):
    spec.loader.exec_module(phone)
FIXTURE = "0123456789abcdef0123456789abcdef"


class PrivacyChecks(unittest.TestCase):
    def setUp(self):
        self.environment = patch.dict(os.environ, {}, clear=True)
        self.environment.start()
        self.addCleanup(self.environment.stop)
        phone.HOST = "phone.example"
        phone.PORT = 8185

    def test_invalid_environment_token_never_reaches_http(self):
        for value in ("short", FIXTURE.upper(), FIXTURE + "\r\nInjected: value"):
            with self.subTest(value_length=len(value)), patch.dict(os.environ, {"PHONE_TOKEN": value}), \
                    patch.object(phone.urllib.request, "urlopen", side_effect=AssertionError("unexpected HTTP")):
                with self.assertRaises(SystemExit) as error:
                    phone.fetch("state", 20)
                self.assertEqual(str(error.exception), "driver token must be exactly 32 lowercase hex characters; refresh the stored token or set a valid PHONE_TOKEN")

    def test_loopback_discovery_does_not_print(self):
        requests = []

        def reply(request, timeout):
            requests.append(request)
            payload = {"ok": True, "private": True, "now": FIXTURE} if len(requests) == 1 else {"ok": True}
            return io.BytesIO(json.dumps(payload).encode())

        output = io.StringIO()
        with patch.object(phone, "ensure_tunnel"), patch.object(phone.urllib.request, "urlopen", side_effect=reply), \
                contextlib.redirect_stdout(output), contextlib.redirect_stderr(output):
            self.assertEqual(phone.fetch("state", 20), '{"ok": true}')
        self.assertEqual([request.full_url for request in requests],
                         ["http://127.0.0.1:8185/pref?key=spotifyglass.driver.token", "http://phone.example:8085/state"])
        self.assertIsNone(requests[0].get_header("X-phone-token"))
        self.assertEqual(requests[1].get_header("X-phone-token"), FIXTURE)
        self.assertEqual(output.getvalue(), "")

    def test_startup_disconnects_during_token_lookup_and_command(self):
        replies = [phone.http.client.RemoteDisconnected(), ConnectionResetError(),
                   io.BytesIO(json.dumps({"ok": True, "now": FIXTURE}).encode()),
                   phone.urllib.error.URLError(ConnectionRefusedError()), io.BytesIO(b'{"ok":true}')]
        with patch.object(phone, "ensure_tunnel"), patch.object(phone.time, "sleep"), \
                patch.object(phone.urllib.request, "urlopen", side_effect=replies) as http:
            self.assertEqual(phone.fetch("state", 20), '{"ok":true}')
        for call in http.call_args_list:
            request = call.args[0]
            expected = None if request.host == "127.0.0.1:8185" else FIXTURE
            self.assertEqual(request.get_header("X-phone-token"), expected)

    def test_startup_retry_budget_does_not_echo_credentials(self):
        for timeout, limit in ((1, 1), (20, 3)):
            with self.subTest(timeout=timeout), patch.dict(os.environ, {"PHONE_TOKEN": FIXTURE}), \
                    patch.object(phone.time, "monotonic", return_value=0) as clock, \
                    patch.object(phone.time, "sleep") as sleep, \
                    patch.object(phone.urllib.request, "urlopen", side_effect=BrokenPipeError(FIXTURE)):
                def advance(seconds):
                    clock.return_value += seconds
                    self.assertLessEqual(clock.return_value, limit)

                sleep.side_effect = advance
                with self.assertRaises(SystemExit) as error:
                    phone.fetch("state", timeout)
                self.assertGreater(clock.return_value, 0)
                self.assertEqual(str(error.exception), "the app did not answer; check USB/Tailscale and keep a FLEX build open in the foreground")

    def test_pref_values_require_explicit_public_metadata(self):
        for metadata in ({"private": True}, {}):
            output = io.StringIO()
            payload = json.dumps({"ok": True, "now": FIXTURE, **metadata})
            with patch.object(phone, "fetch", return_value=payload), contextlib.redirect_stdout(output):
                self.assertEqual(phone.run(["pref", "--key", "spotifyglass.driver.token"]), 0)
            self.assertEqual(json.loads(output.getvalue())["now"], "[redacted]")
        output = io.StringIO()
        with patch.object(phone, "fetch", return_value='{"ok":true,"private":false,"now":7}'), contextlib.redirect_stdout(output):
            self.assertEqual(phone.run(["pref", "--key", "spotifyglass.font"]), 0)
        self.assertEqual(json.loads(output.getvalue())["now"], 7)

    def test_header_and_network_errors_do_not_echo_credentials(self):
        for failure in (ValueError(FIXTURE), OSError(FIXTURE), phone.http.client.InvalidURL(FIXTURE)):
            with patch.dict(os.environ, {"PHONE_TOKEN": FIXTURE}), \
                    patch.object(phone.urllib.request, "urlopen", side_effect=[failure]):
                with self.assertRaises(SystemExit) as error:
                    phone.fetch("state", 20)
                self.assertEqual(str(error.exception), "the app did not answer; check USB/Tailscale and keep a FLEX build open in the foreground")

    def test_http_error_body_is_not_printed(self):
        failure = phone.urllib.error.HTTPError("http://phone.example", 403, FIXTURE, {}, io.BytesIO(FIXTURE.encode()))
        with patch.dict(os.environ, {"PHONE_TOKEN": FIXTURE}), patch.object(phone.urllib.request, "urlopen", side_effect=[failure]):
            with self.assertRaises(SystemExit) as error:
                phone.fetch("state", 20)
        self.assertEqual(str(error.exception), "the driver rejected the HTTP request; check the connection and credential")

    def test_malformed_response_is_not_echoed(self):
        with patch.object(phone, "fetch", return_value="invalid " + FIXTURE):
            with self.assertRaises(SystemExit) as error:
                phone.run(["pref", "--key", "spotifyglass.driver.token"])
        self.assertEqual(str(error.exception), "not a driver answer: use a FLEX build with the phone driver")


class DriverSocketChecks(unittest.TestCase):
    def serve(self, *, drop_first=False):
        commands = []

        class Handler(BaseHTTPRequestHandler):
            def handle(self):
                nonlocal drop_first
                if drop_first:
                    drop_first = False
                    return
                super().handle()

            def do_GET(self):
                commands.append(self.path)
                if self.path == "/next":
                    self.connection.sendall(b"HTTP/1.0 200 OK\r\nX-Private: " + FIXTURE.encode())
                    self.connection.setsockopt(socket.SOL_SOCKET, socket.SO_LINGER, struct.pack("ii", 1, 0))
                    return
                self.connection.sendall(b"HTTP/1.0 200 OK\r\nContent-Length: 2\r\n\r\n{}")

        stack = contextlib.ExitStack()
        self.addCleanup(stack.close)
        server = stack.enter_context(HTTPServer(("127.0.0.1", 0), Handler))
        server.shutdown_request = server.close_request
        thread = threading.Thread(target=server.serve_forever, args=(0.01,))
        thread.start()
        stack.callback(thread.join)
        stack.callback(server.shutdown)
        stack.enter_context(patch.dict(os.environ, {"no_proxy": "127.0.0.1"}))
        stack.enter_context(patch.multiple(phone, HOST="", PORT=server.server_port, ensure_tunnel=lambda: None))
        return commands

    def test_partial_response_reset_does_not_repeat_next(self):
        commands = self.serve()
        with self.assertRaises(SystemExit) as error:
            phone.fetch("next", 5)
        self.assertEqual(commands.count("/next"), 1)
        self.assertEqual(str(error.exception), "the app did not answer; check USB/Tailscale and keep a FLEX build open in the foreground")

    def test_gain_recovers_after_startup_drop(self):
        commands = self.serve(drop_first=True)
        self.assertEqual(phone.fetch("gain?arg=0", 5), "{}")
        self.assertEqual(commands.count("/gain?arg=0"), 1)


class TunnelChecks(unittest.TestCase):
    def setUp(self):
        self.driver = importlib.util.module_from_spec(spec)
        env = {"PHONE_UDID": "  ALPHA # device ", "PHONE_PORT": " 8185 # local",
               "PHONE_DEVICE_PORT": " 8285 # driver"}
        with patch.dict(os.environ, env, clear=True):
            spec.loader.exec_module(self.driver)
        mocks = contextlib.ExitStack()
        self.addCleanup(mocks.close)
        self.open = mocks.enter_context(patch.object(self.driver, "port_open", return_value=True))
        mocks.enter_context(patch.object(phone.shutil, "which", return_value="/bin/iproxy"))
        self.spawn = mocks.enter_context(patch.object(phone.subprocess, "Popen"))
        self.inspect = mocks.enter_context(patch.object(phone.subprocess, "check_output"))
        self.http = mocks.enter_context(patch.object(phone.urllib.request, "urlopen"))

    def test_spawn_usb_tunnel_and_use_local_endpoint(self):
        self.open.side_effect = [False, True]
        self.inspect.side_effect = ["42", "iproxy -s 127.0.0.1 -l -u ALPHA 8185:8285"]
        self.http.return_value = io.BytesIO(b"{}")
        self.driver.fetch("state", 20)
        self.assertEqual(self.spawn.call_args.args[0],
                         ["iproxy", "-s", "127.0.0.1", "-l", "-u", "ALPHA", "8185:8285"])
        self.assertEqual(self.http.call_args.args[0].full_url, "http://127.0.0.1:8185/state")

    def test_reuse_only_verified_device(self):
        for option in ("-u ALPHA", "-uALPHA", "--udid ALPHA", "--udid=ALPHA"):
            with self.subTest(option=option):
                self.inspect.side_effect = ["42\n", f"/bin/iproxy {option} --source=127.0.0.1 8185:8285"]
                self.driver.ensure_tunnel()
                self.assertEqual([call.args[0] for call in self.inspect.call_args_list[-2:]], [
                    ("lsof", "-nP", "-iTCP:8185", "-sTCP:LISTEN", "-t"),
                    ("ps", "-ww", "-o", "args=", "-p", "42")])
        self.spawn.assert_not_called()

    def test_unverified_listener_blocks_http(self):
        for listener in ("other -u ALPHA 8185:8285", "iproxy 8185:8285", "iproxy -u OTHER 8185:8285",
                         "iproxy -u ALPHA 8185:8085", "iproxy -u ALPHA -s 0.0.0.0 8185:8285",
                         "iproxy -n -u ALPHA 8185:8285", OSError()):
            with self.subTest(listener=listener):
                self.inspect.side_effect = ["42\n43", "iproxy -u ALPHA 8185:8285", listener]
                with self.assertRaisesRegex(SystemExit, "PHONE_PORT"):
                    self.driver.fetch("state", 20)
        self.http.assert_not_called()
        self.spawn.assert_not_called()

    def test_startup_failure_reports_usb_visibility_during_token_lookup(self):
        self.open.return_value = False
        self.driver.HOST = "phone.example"
        self.inspect.return_value = "OTHER\n"
        with patch.object(phone.time, "sleep"), patch.dict(os.environ, {}, clear=True), \
                self.assertRaisesRegex(SystemExit, "not visible over USB"):
            self.driver.fetch("state", 20)
        self.assertEqual(self.inspect.call_args.args[0], ("idevice_id", "-l"))
        self.assertEqual([call.args[0][0] for call in self.spawn.call_args_list], ["iproxy"])
        self.http.assert_not_called()

    def test_existing_simulator_and_harness_need_no_proxy(self):
        for port in ("8086", "8095"):
            self.driver.UDID = ""
            self.driver.PORT = int(port)
            self.http.return_value = io.BytesIO(b"{}")
            self.driver.fetch("state", 20)
            self.assertEqual(self.http.call_args.args[0].full_url, f"http://127.0.0.1:{port}/state")
        self.inspect.assert_not_called()
        self.spawn.assert_not_called()


if __name__ == "__main__":
    unittest.main()
