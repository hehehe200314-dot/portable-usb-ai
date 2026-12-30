import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

class ProjectConfigTests(unittest.TestCase):
    def test_settings_are_valid_and_localhost_only(self):
        config = json.loads((ROOT / "config" / "settings.json").read_text(encoding="utf-8"))
        self.assertEqual(config["ui_host"], "127.0.0.1")
        self.assertEqual(config["llama_host"], "127.0.0.1")
        self.assertEqual(config["ui_port"], 8080)
        self.assertEqual(config["llama_port"], 8081)

    def test_context_and_online_lease_are_bounded(self):
        config = json.loads((ROOT / "config" / "settings.json").read_text(encoding="utf-8"))
        self.assertGreaterEqual(config["context_size"], 512)
        self.assertLessEqual(config["context_size"], 4096)
        self.assertGreaterEqual(config["online_minutes"], 1)
        self.assertLessEqual(config["online_minutes"], 60)

    def test_required_app_files_exist(self):
        for name in ("app/server.py", "scripts/Firewall.ps1", "scripts/Install.ps1", "START.bat", "INSTALL.bat"):
            self.assertTrue((ROOT / name).is_file(), name)

if __name__ == "__main__":
    unittest.main()
