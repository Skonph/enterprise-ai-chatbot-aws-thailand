"""Validate zero-dependency OOXML UAT attestation workbook exporter (`EC-01`..`EC-30`)."""

from __future__ import annotations

import importlib.util
import json
import os
import tempfile
import unittest
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def _load_exporter():
    path = ROOT / "scripts" / "export_uat_attestation.py"
    spec = importlib.util.spec_from_file_location("ec_uat_exporter_test", str(path))
    mod = importlib.util.module_from_spec(spec)
    assert spec and spec.loader
    spec.loader.exec_module(mod)
    return mod


class TestUatAttestationExporter(unittest.TestCase):
    def test_template_workbook_valid_ooxml_5_tabs_30_cases(self) -> None:
        xlsx_path = ROOT / "docs" / "Enterprise-AI-Chatbot-MVP-Test-Procedure.xlsx"
        self.assertTrue(xlsx_path.exists(), "Regenerated template .xlsx must exist in docs/")

        with zipfile.ZipFile(xlsx_path, "r") as zf:
            names = set(zf.namelist())
            for req in (
                "[Content_Types].xml",
                "xl/workbook.xml",
                "xl/styles.xml",
                "xl/worksheets/sheet1.xml",
                "xl/worksheets/sheet2.xml",
                "xl/worksheets/sheet3.xml",
                "xl/worksheets/sheet4.xml",
                "xl/worksheets/sheet5.xml",
            ):
                self.assertIn(req, names)
                ET.fromstring(zf.read(req))

            wb_xml = zf.read("xl/workbook.xml").decode("utf-8")
            self.assertIn("Executive Summary", wb_xml)
            self.assertIn("Test Procedures", wb_xml)
            self.assertIn("Compliance Control Matrix", wb_xml)
            self.assertIn("Reference &amp; CLI Checks", wb_xml)
            self.assertIn("Attestation Sign-Off", wb_xml)

            s2_root = ET.fromstring(zf.read("xl/worksheets/sheet2.xml"))
            ns = {"m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}
            l_statuses = [
                "".join(c.itertext())
                for c in s2_root.findall(".//m:c", ns)
                if c.attrib.get("r", "").startswith("L") and int(c.attrib["r"][1:]) >= 5
            ]
            self.assertEqual(len(l_statuses), 30)
            self.assertTrue(
                all(v == "Not Run" for v in l_statuses),
                f"Committed template must stay clean Not Run, got: {set(l_statuses)}",
            )

            s3_xml = zf.read("xl/worksheets/sheet3.xml").decode("utf-8")
            self.assertIn("COUNTIFS", s3_xml)

            s4_xml = zf.read("xl/worksheets/sheet4.xml").decode("utf-8")
            self.assertIn("amazon.nova-lite-v1:0", s4_xml)
            self.assertNotIn("apac.amazon.nova-lite-v1:0", s4_xml)
            self.assertIn("ghcr.io/&lt;org&gt;/thai-ai-gateway:&lt;tag&gt;", s4_xml)
            for name in zf.namelist():
                if name.endswith(".xml"):
                    content = zf.read(name).decode("utf-8")
                    self.assertNotIn("ghcr.io/skonph/", content, f"Hardcoded org image found in {name}")
                    self.assertNotIn("github.com/Skonph/", content, f"Hardcoded org URL found in {name}")

    def test_hydrate_mode_and_sha256_bundle(self) -> None:
        exp = _load_exporter()
        with tempfile.TemporaryDirectory() as tmpdir:
            tmp = Path(tmpdir)
            audit_json = tmp / "portfolio_audit_report.json"
            audit_json.write_text(
                json.dumps({"verdict": "PASS", "generated_at": "2026-12-22T08:00:00Z"}),
                encoding="utf-8",
            )
            out_xlsx = tmp / "EnterpriseChat-UAT-Attested.xlsx"
            bundle = tmp / "bundle"
            rc = exp.main(
                [
                    "--mode",
                    "hydrate",
                    "--out",
                    str(out_xlsx),
                    "--ci-run",
                    "51000000001",
                    "--audit-json",
                    str(audit_json),
                    "--bundle-dir",
                    str(bundle),
                ]
            )
            self.assertEqual(rc, 0)
            self.assertTrue(out_xlsx.exists())
            self.assertTrue((bundle / "SHA256SUMS").exists())
            sums_text = (bundle / "SHA256SUMS").read_text(encoding="utf-8")
            self.assertIn("EnterpriseChat-UAT-Attested.xlsx", sums_text)
            self.assertIn("portfolio_audit_report.json", sums_text)
            with zipfile.ZipFile(out_xlsx, "r") as zf:
                s2_xml = zf.read("xl/worksheets/sheet2.xml").decode("utf-8")
                self.assertIn("Pass (Auto-CI)", s2_xml)
                self.assertIn("Not Run — Live AWS Required", s2_xml)
                self.assertIn("51000000001", s2_xml)


if __name__ == "__main__":
    unittest.main()
