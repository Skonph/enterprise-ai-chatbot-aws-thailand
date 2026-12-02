"""
Multi-format enterprise document parser and overlapping text chunker.
Supports .pdf, .docx, .md, and .txt with ACL group metadata extraction.
"""

import io
import json
import os
import re
from typing import Any, Dict, List, Tuple


def parse_frontmatter(text: str) -> Tuple[Dict[str, Any], str]:
    """Parse optional YAML-like frontmatter block (--- ... ---) for doc metadata & acl_groups."""
    if not text.startswith("---"):
        return {}, text
    parts = text.split("---", 2)
    if len(parts) < 3:
        return {}, text
    raw_meta, body = parts[1], parts[2].strip()
    meta: Dict[str, Any] = {}
    for line in raw_meta.splitlines():
        if ":" not in line:
            continue
        k, v = line.split(":", 1)
        k = k.strip()
        v = v.strip()
        if v.startswith("[") and v.endswith("]"):
            try:
                meta[k] = json.loads(v)
                continue
            except Exception:
                pass
        meta[k] = v.strip('"').strip("'")
    return meta, body


def extract_text(filename: str, raw_bytes: bytes) -> str:
    """Extract plain text from PDF, DOCX, Markdown, or TXT bytes."""
    ext = os.path.splitext(filename.lower())[1]
    if ext == ".pdf":
        from pypdf import PdfReader

        reader = PdfReader(io.BytesIO(raw_bytes))
        pages = [page.extract_text() or "" for page in reader.pages]
        return "\n\n".join(p.strip() for p in pages if p.strip())

    if ext == ".docx":
        from docx import Document

        doc = Document(io.BytesIO(raw_bytes))
        paras = [p.text.strip() for p in doc.paragraphs if p.text.strip()]
        return "\n\n".join(paras)

    return raw_bytes.decode("utf-8", errors="replace")


def chunk_text(text: str, chunk_size: int = 550, overlap: int = 90) -> List[str]:
    """Split text cleanly along whitespace boundaries into overlapping chunks."""
    cleaned = re.sub(r"\n{3,}", "\n\n", text).strip()
    if not cleaned:
        return []
    if len(cleaned) <= chunk_size:
        return [cleaned]

    chunks: List[str] = []
    start = 0
    n = len(cleaned)
    while start < n:
        end = min(n, start + chunk_size)
        if end < n:
            split_at = cleaned.rfind(" ", start + int(chunk_size * 0.6), end)
            if split_at > start:
                end = split_at
        piece = cleaned[start:end].strip()
        if piece:
            chunks.append(piece)
        if end >= n:
            break
        start = max(start + 1, end - overlap)
    return chunks


def prepare_document_chunks(
    filename: str,
    raw_bytes: bytes,
    default_acl_groups: List[str] = None,
    default_classification: str = "general",
) -> List[Dict[str, Any]]:
    """Parse bytes -> extract metadata -> chunk into indexable records."""
    raw_text = extract_text(filename, raw_bytes)
    meta, body = parse_frontmatter(raw_text)

    acl_groups = meta.get("acl_groups") or default_acl_groups or ["all-employees"]
    if isinstance(acl_groups, str):
        acl_groups = [g.strip() for g in acl_groups.split(",") if g.strip()]

    classification = str(meta.get("classification") or default_classification)
    title = str(meta.get("title") or os.path.basename(filename))
    doc_id = str(meta.get("doc_id") or os.path.basename(filename))

    chunks = chunk_text(body)
    records = []
    for idx, content in enumerate(chunks):
        records.append(
            {
                "chunk_id": f"{doc_id}::chunk-{idx}",
                "doc_id": doc_id,
                "title": title,
                "source": os.path.basename(filename),
                "classification": classification,
                "acl_groups": acl_groups,
                "chunk_index": idx,
                "content": content,
            }
        )
    return records
