#!/usr/bin/env python3
"""Offline regression tests; no deployment, network requests or host config writes.

Run: python3 sh/test_node_info.py
"""
import os
from pathlib import Path
import shlex
import subprocess
import tempfile
import unittest
from urllib.parse import parse_qs, quote, urlsplit

SCRIPT = Path(__file__).with_name("deploy.sh").resolve()
VLESS = """
VLESS_PORT=443
VLESS_UUID=test-uuid
VLESS_PUBLIC_KEY=test-public-key
VLESS_PRIVATE_KEY=test-private-key-must-not-be-shown
VLESS_SHORT_ID=1234
CORE=sing-box
"""
MTG = "MTG_PORT=55555; MTG_SECRET=ee-test-secret-value"
ALL_NODES = VLESS + """
SNELL_PORT=8443; SNELL_PSK=test-psk; SNELL_ENGINE=official
ANYTLS_PORT=9443; ANYTLS_PASSWORD=test-anytls-password
NOWHERE_PORT=2077; NOWHERE_KEY=test-nowhere-key; NOWHERE_PUBLIC_HOST=node.example.com
SOCKS_PORT=1080; SOCKS_PASS=test-socks-password
""" + MTG
HEADINGS = ["VLESS-Reality", "Snell", "AnyTLS", "Nowhere", "SOCKS5", "MTProto (mtg)"]


class NodeInfoTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="node-info-test-")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    def bash(self, code):
        setup = """
source "$1"
CONFIG_DIR="$2/dry-run/etc/node-deploy"
CONFIG_FILE="$CONFIG_DIR/config.env"
MTG_BIN="$2/no-mtg"
MTG_CONFIG="$2/mtg.toml"
NODE_ADDRESS=node.example.com
DRY_RUN=true
"""
        result = subprocess.run(
            ["bash", "-c", setup + code, "test-node-info", str(SCRIPT), str(self.root)],
            cwd=self.root, text=True, capture_output=True, timeout=20,
        )
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout, result.stderr

    def cli(self, *args):
        result = subprocess.run(
            ["bash", str(SCRIPT), "--dry-run", *args], cwd=self.root,
            text=True, capture_output=True, timeout=20,
        )
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout, result.stderr

    def mock_mtg(self, url=None, fail=False):
        binary = self.root / "mtg"
        binary.write_text("#!/usr/bin/env bash\n" + (
            "exit 1\n" if fail else
            "printf '%s\\n' " + shlex.quote('{"tg_url": "' + url + '"}') + "\n"
        ))
        binary.chmod(0o700)
        (self.root / "mtg.toml").write_text("# synthetic test config\n")
        return 'DRY_RUN=false; MTG_BIN="$2/mtg"; '

    def assert_headings(self, output, expected):
        for name in HEADINGS:
            self.assertEqual(output.count(f"--- {name} ---"), int(name in expected), name)

    def test_source_does_not_run_main(self):
        output, errors = self.bash("echo sourced")
        self.assertEqual(output.strip(), "sourced")
        self.assertEqual(errors, "")

    def test_empty_config_does_not_show_default_protocols(self):
        output, _ = self.bash("MODE=all; show_info")
        self.assert_headings(output, [])
        self.assertIn("未找到已保存的完整节点配置", output)

    def test_last_mode_does_not_hide_other_saved_nodes(self):
        output, _ = self.bash(ALL_NODES + "\nMODE=mtproto; save_config; show_info")
        self.assert_headings(output, HEADINGS)
        self.assertNotIn("test-private-key-must-not-be-shown", output)

    def test_mode_all_does_not_invent_unconfigured_nodes(self):
        output, _ = self.bash(MTG + "; MODE=all; save_config; show_info")
        self.assert_headings(output, ["MTProto (mtg)"])

    def test_separate_deployments_preserve_previous_protocol(self):
        self.bash(VLESS + "\nMODE=vless; save_config")
        self.bash("load_config; " + MTG + "; MODE=mtproto; save_config")
        output, _ = self.bash("show_info")
        self.assert_headings(output, ["VLESS-Reality", "MTProto (mtg)"])
        config = self.root / "dry-run/etc/node-deploy/config.env"
        self.assertEqual(os.stat(config).st_mode & 0o777, 0o600)

    def test_missing_mode_still_shows_saved_nodes(self):
        output, _ = self.bash(VLESS + "\nMODE=''; save_config; show_info")
        self.assert_headings(output, ["VLESS-Reality"])

    def test_partial_credentials_do_not_produce_broken_links(self):
        output, _ = self.bash("VLESS_PORT=443; SNELL_PORT=8443; ANYTLS_PORT=9443; "
                              "NOWHERE_PORT=2077; SOCKS_PORT=1080; MTG_PORT=55555; show_info")
        self.assert_headings(output, [])

    def test_socks_without_auth_is_configured(self):
        output, _ = self.bash("SOCKS_PORT=1080; SOCKS_NO_AUTH=true; SOCKS_USER=''; show_info")
        self.assert_headings(output, ["SOCKS5"])
        self.assertIn("开放代理", output)
        self.assertIn("socks5://node.example.com:1080", output)

    def test_socks_telegram_link_includes_saved_credentials(self):
        output, _ = self.bash("SOCKS_PORT=1080; SOCKS_USER=test-user; "
                              "SOCKS_PASS=test-password; generate_socks5_tme")
        link = urlsplit(output.strip())
        self.assertEqual((link.scheme, link.netloc, link.path), ("https", "t.me", "/socks"))
        self.assertEqual(parse_qs(link.query), {
            "server": ["node.example.com"], "port": ["1080"],
            "user": ["test-user"], "pass": ["test-password"],
        })

    def test_socks_telegram_link_encodes_special_characters(self):
        user, password = "test user+&?", "test /+&=#%中文"
        output, _ = self.bash("SOCKS_PORT=1080; SOCKS_USER=" + shlex.quote(user) +
                              "; SOCKS_PASS=" + shlex.quote(password) + "; generate_socks5_tme")
        query = parse_qs(urlsplit(output.strip()).query)
        self.assertEqual(query["user"], [user])
        self.assertEqual(query["pass"], [password])
        self.assertEqual(set(query), {"server", "port", "user", "pass"})

    def test_socks_telegram_without_auth_omits_even_stale_credentials(self):
        output, _ = self.bash("SOCKS_PORT=1080; SOCKS_NO_AUTH=true; SOCKS_USER=old-user; "
                              "SOCKS_PASS=old-password; generate_socks5_tme")
        self.assertEqual(parse_qs(urlsplit(output.strip()).query), {
            "server": ["node.example.com"], "port": ["1080"],
        })
        self.assertNotIn("old-", output)

    def test_socks_links_support_ipv6(self):
        output, _ = self.bash("NODE_ADDRESS=2001:db8::1; SOCKS_PORT=1080; "
                              "SOCKS_NO_AUTH=true; generate_socks5_uri; generate_socks5_tme")
        generic, telegram = output.splitlines()
        self.assertEqual(urlsplit(generic).hostname, "2001:db8::1")
        self.assertEqual(urlsplit(generic).port, 1080)
        self.assertEqual(parse_qs(urlsplit(telegram).query)["server"], ["2001:db8::1"])

    def test_socks_info_displays_exactly_two_links_in_both_modes(self):
        for full in ("false", "true"):
            with self.subTest(full=full):
                output, _ = self.bash("SOCKS_PORT=1080; SOCKS_PASS=test-password; "
                                      "show_qr() { :; }; show_info " + full)
                links = [line for line in output.splitlines()
                         if line.startswith(("socks5://", "https://t.me/socks?", "tg://"))]
                self.assertEqual(len(links), 2)
                self.assertTrue(links[0].startswith("socks5://"))
                self.assertTrue(links[1].startswith("https://t.me/socks?"))

    def test_socks_telegram_encoding_works_without_python(self):
        output, _ = self.bash("SOCKS_PORT=1080; SOCKS_USER='test+user'; "
                              "SOCKS_PASS='test&pass=/?'; command_exists() { return 1; }; "
                              "generate_socks5_tme")
        query = parse_qs(urlsplit(output.strip()).query)
        self.assertEqual(query["user"], ["test+user"])
        self.assertEqual(query["pass"], ["test&pass=/?"])

    def test_compact_info_omits_noise_and_does_not_call_qr(self):
        output, errors = self.bash(ALL_NODES + """
show_qr() { echo QR_SHOULD_NOT_RUN; }
show_info
""")
        for text in ["部署模式", "配置文件", "并发上限", "Secret", "tg://proxy?", "Portal URL",
                     "Clash.Meta 配置", "sing-box 客户端配置", "QR_SHOULD_NOT_RUN"]:
            self.assertNotIn(text, output)
        self.assertIn("https://t.me/proxy?server=node.example.com&port=55555&secret=", output)
        self.assertIn("--info-full", output)
        self.assertEqual(errors, "")

    def test_full_info_retains_client_configs_and_optional_qr(self):
        output, errors = self.bash(ALL_NODES + """
show_qr() { echo QR_CALLED; }
show_info true
""")
        self.assert_headings(output, HEADINGS)
        for text in ["配置文件", "并发上限", "Secret", "tg://proxy?server=", "Portal URL",
                     "Clash.Meta 配置", "sing-box 客户端配置", "QR_CALLED"]:
            self.assertIn(text, output)
        self.assertNotIn("test-private-key-must-not-be-shown", output)
        self.assertEqual(errors, "")

    def test_qr_missing_is_silent(self):
        output, errors = self.bash("command_exists() { return 1; }; show_qr test-link")
        self.assertEqual(output + errors, "")

    def test_mtg_missing_server_is_repaired_and_encoded_secret_preserved(self):
        mock = self.mock_mtg("tg://proxy?port=55555&secret=encoded-test%2B%2F%3D")
        output, _ = self.bash(MTG + "; " + mock + "generate_mtproto_tme")
        query = parse_qs(urlsplit(output.strip()).query)
        self.assertEqual(query, {"server": ["node.example.com"], "port": ["55555"],
                                 "secret": ["encoded-test+/="]})

    def test_mtg_reported_address_and_port_do_not_override_saved_values(self):
        mock = self.mock_mtg("tg://proxy?server=127.0.0.1&port=1&secret=test-secret")
        output, _ = self.bash(MTG + "; " + mock + "generate_mtproto_tg")
        query = parse_qs(urlsplit(output.strip()).query)
        self.assertEqual(query["server"], ["node.example.com"])
        self.assertEqual(query["port"], ["55555"])

    def test_mtg_failure_falls_back_to_saved_secret(self):
        mock = self.mock_mtg(fail=True)
        output, _ = self.bash(MTG + "; " + mock + "generate_mtproto_tg")
        self.assertIn("server=node.example.com&port=55555&secret=ee-test-secret-value", output)

    def test_mtg_base64_secret_and_ipv6_are_url_encoded(self):
        output, _ = self.bash("NODE_ADDRESS=2001:db8::1; MTG_PORT=55555; "
                              "MTG_SECRET='test+/='; generate_mtproto_tg")
        query = parse_qs(urlsplit(output.strip()).query)
        self.assertEqual(query["server"], ["2001:db8::1"])
        self.assertEqual(query["secret"], ["test+/="])

    def test_url_encoding_without_python_matches_standard_library(self):
        sample = 'test +/=&?#:@[]%"中文'
        output, _ = self.bash("command_exists() { return 1; }; url_encode " + shlex.quote(sample))
        self.assertEqual(output, quote(sample, safe=""))

    def test_cli_info_and_full_use_saved_config_without_deploying(self):
        self.bash(ALL_NODES + "\nMODE=mtproto; save_config")
        output, _ = self.cli("--info")
        self.assert_headings(output, HEADINGS)
        self.assertNotIn("并发上限", output)
        output, _ = self.cli("--info-full")
        self.assert_headings(output, HEADINGS)
        self.assertIn("并发上限", output)

    def test_reality_anytls_full_info_has_keys_and_compatibility_notice(self):
        output, _ = self.bash("ANYTLS_PORT=9443; ANYTLS_PASSWORD=test-password; "
                              "ANYTLS_SECURITY=reality; ANYTLS_PUBLIC_KEY=test-public; "
                              "ANYTLS_SHORT_ID=1234; show_info true")
        self.assertIn("PublicKey  : test-public", output)
        self.assertIn("ShortId    : 1234", output)
        self.assertIn("Surge 不支持 AnyTLS Reality", output)

    def test_snell_singbox_full_info_retains_native_config(self):
        output, errors = self.bash("SNELL_PORT=8443; SNELL_PSK=test-psk; "
                                  "SNELL_ENGINE=singbox; SNELL_VERSION=6; SNELL_OBFS=none; "
                                  "show_info true")
        self.assert_headings(output, ["Snell"])
        self.assertIn('"type": "snell"', output)
        self.assertIn('"version": 6', output)
        self.assertIn("Clash.Meta 配置", output)
        self.assertNotIn("Obfs Host", output)
        self.assertEqual(errors, "")

    def test_info_does_not_modify_saved_config(self):
        self.bash(ALL_NODES + "\nMODE=mtproto; save_config")
        config = self.root / "dry-run/etc/node-deploy/config.env"
        before = config.read_bytes()
        self.bash("show_info; show_info true")
        self.assertEqual(config.read_bytes(), before)

    def test_noninteractive_menu_can_exit_after_info(self):
        output, _ = self.bash(MTG + "; save_config; interactive_menu <<< $'10\\n0'")
        self.assert_headings(output, ["MTProto (mtg)"])
        self.assertNotIn("按任意键", output)


if __name__ == "__main__":
    unittest.main(verbosity=2)
