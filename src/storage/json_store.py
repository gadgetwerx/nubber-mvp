# path: src/storage/json_store.py
from __future__ import annotations
import json
import os
from typing import Dict, Any, Iterable

# Save alongside the repo root as nubs_store.json
DEFAULT_PATH = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "nubs_store.json"))

def load_store(path: str = DEFAULT_PATH) -> Dict[str, Any]:
    """Return a dict loaded from JSON; {} if file missing/corrupt."""
    try:
        if not os.path.exists(path):
            return {}
        with open(path, "r", encoding="utf-8") as f:
            data = json.load(f)
            return data if isinstance(data, dict) else {}
    except Exception:
        return {}

def save_store(store: Dict[str, Any], path: str = DEFAULT_PATH) -> None:
    """Atomic write to avoid corruption."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = f"{path}.tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(store, f, ensure_ascii=False, indent=2)
    os.replace(tmp, path)

def export_iter(items: Iterable[Any]) -> Dict[str, Any]:
    """Build {id: obj} from Pydantic models or dicts for saving."""
    out: Dict[str, Any] = {}
    for it in items:
        if hasattr(it, "model_dump"):
            d = it.model_dump()
        elif isinstance(it, dict):
            d = it
        else:
            continue
        _id = d.get("id")
        if isinstance(_id, str) and _id:
            out[_id] = d
    return out
