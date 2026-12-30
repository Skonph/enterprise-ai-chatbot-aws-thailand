"""
Executable Architectural Invariants for EnterpriseChat (Python + Terraform IaC).
Automatically executed by `python3 -m unittest discover -s tests -v` in CI.
"""

from __future__ import annotations

import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[1]


class TestEnterpriseChatContractInvariants(unittest.TestCase):
    def test_agents_md_stays_lean(self):
        agents_path = REPO_ROOT / "AGENTS.md"
        self.assertTrue(agents_path.is_file(), "AGENTS.md must exist at repo root")
        line_count = len(agents_path.read_text(encoding="utf-8").splitlines())
        self.assertLessEqual(line_count, 120, f"AGENTS.md bloated ({line_count} lines > 120)")

    def test_prod_thailand_has_zero_trivyignore(self):
        prod_dir = REPO_ROOT / "infra" / "terraform" / "environments" / "prod-thailand"
        if not prod_dir.is_dir():
            self.skipTest("prod-thailand directory not present")
        ignores = list(prod_dir.rglob(".trivyignore*"))
        self.assertEqual(ignores, [], f"Zero .trivyignore allowed in prod-thailand/: {ignores}")

    def test_terraform_modules_expose_variables_and_outputs(self):
        modules_dir = REPO_ROOT / "infra" / "terraform" / "modules"
        self.assertTrue(modules_dir.is_dir(), "infra/terraform/modules/ missing")
        module_dirs = [p for p in sorted(modules_dir.iterdir()) if p.is_dir()]
        self.assertGreater(len(module_dirs), 0)
        for mod in module_dirs:
            self.assertTrue(
                (mod / "variables.tf").is_file(),
                f"Terraform module '{mod.name}' missing variables.tf contract",
            )
            self.assertTrue(
                (mod / "outputs.tf").is_file(),
                f"Terraform module '{mod.name}' missing outputs.tf contract",
            )


if __name__ == "__main__":
    unittest.main()
