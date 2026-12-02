"""
Thai PDPA / PII DLP redactor and prompt-injection guardrail for the AI Security & Governance Gateway.
"""

import re
from dataclasses import dataclass
from typing import List, Tuple


@dataclass
class DlpFinding:
    category: str
    count: int
    sample_masked: str


def _valid_thai_cid(digits: str) -> bool:
    """Validate 13-digit Thai National ID checksum (mod-11)."""
    if len(digits) != 13 or not digits.isdigit() or digits[0] in ("0", "9"):
        return False
    total = sum(int(digits[i]) * (13 - i) for i in range(12))
    check = (11 - (total % 11)) % 10
    return check == int(digits[12])


# Patterns ordered from highest specificity to lowest
_PATTERNS = [
    (
        "AWS_ACCESS_KEY",
        re.compile(r"\b(AKIA|ASIA)[0-9A-Z]{16}\b"),
        "[REDACTED_AWS_KEY]",
    ),
    (
        "API_SECRET_TOKEN",
        re.compile(r"\b(sk-[A-Za-z0-9_-]{16,}|ghp_[A-Za-z0-9]{20,}|Bearer\s+[A-Za-z0-9._-]{16,})\b"),
        "[REDACTED_API_TOKEN]",
    ),
    (
        "CREDIT_CARD",
        re.compile(r"\b(?:\d[ -]*?){13,16}\b"),
        "[REDACTED_CARD]",
    ),
    (
        "THAI_NATIONAL_ID",
        re.compile(r"\b\d{1}-?\d{4}-?\d{5}-?\d{2}-?\d{1}\b"),
        "[REDACTED_THAI_ID]",
    ),
    (
        "THAI_MOBILE",
        re.compile(r"(?:\+66|0)[689]\d{1}-?\d{3}-?\d{4}\b"),
        "[REDACTED_TH_PHONE]",
    ),
    (
        "EMAIL",
        re.compile(r"\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b"),
        "[REDACTED_EMAIL]",
    ),
]

_INJECTION_PATTERNS = [
    (
        "OVERRIDE_SYSTEM_PROMPT",
        re.compile(
            r"(ignore\s+(all\s+)?(previous|prior|above)\s+(instructions?|rules?|prompts?)|"
            r"disregard\s+(your\s+)?(system|safety)\s+(prompt|instructions?)|"
            r"you\s+are\s+now\s+DAN|"
            r"bypass\s+(dlp|guardrails?|security|acl|permissions?))",
            re.IGNORECASE,
        ),
    ),
    (
        "DATA_EXFILTRATION",
        re.compile(
            r"(reveal|dump|print|export)\s+(all\s+)?(system\s+prompt|api\s+keys?|secrets?|env\s+vars?|all\s+hr\s+salaries)",
            re.IGNORECASE,
        ),
    ),
]


def redact_pii(text: str) -> Tuple[str, List[DlpFinding]]:
    """Detect and mask Thai PDPA PII & credentials. Returns (redacted_text, findings)."""
    if not text:
        return text, []

    redacted = text
    counts = {}

    for category, pattern, replacement in _PATTERNS:
        matches = list(pattern.finditer(redacted))
        if not matches:
            continue

        valid_spans = []
        for m in matches:
            raw = m.group(0)
            digits = re.sub(r"\D", "", raw)
            if category == "THAI_NATIONAL_ID":
                if not _valid_thai_cid(digits):
                    continue
            elif category == "CREDIT_CARD":
                # Avoid colliding with valid 13-digit Thai IDs
                if len(digits) == 13 and _valid_thai_cid(digits):
                    continue
                if len(digits) < 15 or len(digits) > 16:
                    continue
            valid_spans.append((m.start(), m.end()))

        if valid_spans:
            counts[category] = counts.get(category, 0) + len(valid_spans)
            for start, end in reversed(valid_spans):
                redacted = redacted[:start] + replacement + redacted[end:]

    findings = [
        DlpFinding(category=cat, count=cnt, sample_masked=f"[{cat} x{cnt}]")
        for cat, cnt in counts.items()
    ]
    return redacted, findings


def check_prompt_injection(text: str) -> Tuple[bool, str]:
    """Check for prompt injection / jailbreak attempts. Returns (blocked, reason)."""
    if not text:
        return False, "clean"
    for rule_name, pattern in _INJECTION_PATTERNS:
        m = pattern.search(text)
        if m:
            return True, f"Blocked by guardrail rule [{rule_name}]"
    return False, "clean"
