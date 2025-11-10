# path: src/routes/nubs.py
from __future__ import annotations

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field
from typing import Literal, Optional, List, Dict, Tuple
from datetime import datetime
import uuid
import re

from src.storage.json_store import load_store, save_store, export_iter
from src.ingest.get_transcript import get_transcript
from src.summarize.make_nub import make_nub

router = APIRouter(prefix="/nubs", tags=["nubs"])

# ---------------------------
# Models
# ---------------------------

class NubRequest(BaseModel):
    url: str
    points: Literal[1, 3, 5] = Field(..., description="Number of key points")
    tone: Literal["facts", "auth"] = Field(..., description="Tone of summary")


class Evidence(BaseModel):
    timestamp: str
    text: str


class Nub(BaseModel):
    id: str
    title: str
    summary: str
    key_points: List[str]
    evidence: List[Evidence]
    created_at: str
    duration: int
    source_url: str
    audio_url: Optional[str] = None


class NubResponse(BaseModel):
    nub_id: str


# ---------------------------
# Helpers
# ---------------------------

def split_sentences(text: str) -> List[str]:
    sentences = re.split(r"[.!?]+", text)
    return [s.strip() for s in sentences if s.strip()]


def normalize_points(points: List[str], want: int, transcript: str, summary: str) -> List[str]:
    normalized: List[str] = []
    seen: set[str] = set()

    # de-dupe, condense, cap length
    for p in points:
        clean = re.sub(r"\s+", " ", p.strip())
        if len(clean) > 140:
            clean = clean[:137] + "..."
        key = clean.lower()
        if clean and key not in seen:
            seen.add(key)
            normalized.append(clean)

    # backfill from summary sentences
    if len(normalized) < want:
        for sent in split_sentences(summary):
            if len(normalized) >= want:
                break
            clean = re.sub(r"\s+", " ", sent.strip())
            if len(clean) > 140:
                clean = clean[:137] + "..."
            key = clean.lower()
            if clean and key not in seen:
                seen.add(key)
                normalized.append(clean)

    # backfill from transcript slices
    if len(normalized) < want:
        words = transcript.split()
        chunk_size = max(15, len(words) // max(want * 2, 1))
        for i in range(want - len(normalized)):
            start = i * chunk_size
            chunk = " ".join(words[start:start + chunk_size]).strip()
            if not chunk:
                continue
            clean = re.sub(r"\s+", " ", chunk)
            if len(clean) > 140:
                clean = clean[:137] + "..."
            key = clean.lower()
            if key not in seen:
                seen.add(key)
                normalized.append(clean)

    return normalized[: min(want, 5)]


def _build_from_result(result: str) -> Tuple[str, List[str]]:
    """
    Extract summary text and key points from a plain string result.
    Supports both bullet ('- ', '• ') and numbered ('1. ') lists.
    """
    summary_text = result.strip()

    bullet_pattern = re.compile(r"^\s*[-•]\s+(.+)", re.MULTILINE)
    numbered_pattern = re.compile(r"^\s*\d+\.\s+(.+)", re.MULTILINE)

    bullets = bullet_pattern.findall(result)
    numbered = numbered_pattern.findall(result)

    key_points = bullets if bullets else numbered
    return summary_text, key_points


# ---------------------------
# In-memory store + persistence
# ---------------------------

NUB_STORE: Dict[str, Nub] = {}

# Load persisted store (if present) at import time
try:
    raw = load_store()
    NUB_STORE.update({k: Nub(**v) for k, v in raw.items()})
    print(f"[Startup] Loaded {len(NUB_STORE)} nubs from disk")
except Exception as e:
    print(f"[Startup] No existing store loaded: {e}")


# ---------------------------
# Routes
# ---------------------------

@router.post("", response_model=NubResponse)
async def create_nub(request: NubRequest) -> NubResponse:
    # 1) Acquire transcript + meta
    transcript, meta = get_transcript(request.url)
    duration = meta.get("duration", 0) if isinstance(meta, dict) else 0

    # 2) Run summarizer (tolerate older signatures)
    try:
        result = make_nub(transcript, request.points, request.tone)
    except TypeError:
        try:
            result = make_nub(transcript, request.points)
        except TypeError:
            result = make_nub(transcript)

    # 3) Shape output
    if isinstance(result, str):
        summary_text, key_points = _build_from_result(result)
    else:
        summary_text = str(result)
        key_points = []

    key_points = normalize_points(key_points, request.points, transcript, summary_text)

    # Evidence: simple slices for now
    evidence_items: List[Evidence] = []
    words = transcript.split()
    for i in range(min(3, max(1, len(words) // 100 + 1))):
        offset = i * 60
        h = offset // 3600
        m = (offset % 3600) // 60
        s = offset % 60
        timestamp = f"{h:02d}:{m:02d}:{s:02d}"
        start_idx = i * 100
        snippet = " ".join(words[start_idx:start_idx + 20]).strip()
        if snippet:
            evidence_items.append(Evidence(timestamp=timestamp, text=snippet))

    # Title: prefer first transcript slice; fallback label if empty
    title = transcript[:80].strip() if transcript else "Nub Summary"

    # 4) Save to store + persist
    nub_id = str(uuid.uuid4())
    nub = Nub(
        id=nub_id,
        title=title,
        summary=summary_text,
        key_points=key_points,
        evidence=evidence_items,
        created_at=datetime.utcnow().isoformat() + "Z",
        duration=int(duration) if duration is not None else 0,
        source_url=request.url,
        audio_url=None,
    )
    NUB_STORE[nub_id] = nub
    save_store(export_iter(NUB_STORE.values()))

    return NubResponse(nub_id=nub_id)


@router.get("", response_model=List[Nub])
async def list_nubs() -> List[Nub]:
    # Most recent first (ISO timestamps sort as strings)
    return sorted(NUB_STORE.values(), key=lambda n: n.created_at, reverse=True)


@router.get("/{nub_id}", response_model=Nub)
async def get_nub(nub_id: str) -> Nub:
    try:
        return NUB_STORE[nub_id]
    except KeyError:
        raise HTTPException(status_code=404, detail="Nub not found")


@router.delete("/{nub_id}")
async def delete_nub(nub_id: str) -> dict:
    if nub_id in NUB_STORE:
        del NUB_STORE[nub_id]
        save_store(export_iter(NUB_STORE.values()))
        return {"status": "deleted", "nub_id": nub_id}
    raise HTTPException(status_code=404, detail="Nub not found")
