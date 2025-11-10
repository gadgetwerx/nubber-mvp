**Phase:** 7A – FastAPI Bridge Init
**Date:** 2025-11-09
**Summary:** Created src/server.py, FastAPI running on port 3000 with /health endpoint.
**Next:** Implement /nubs and /nub/{id}.

# GadgetWerx • Nubber MVP • Phase Status

**Phase:** 7A — FastAPI Bridge (Operational)
**Date:** 2025-11-09
**Owner:** Skaught + Zeke (+ Claude)

## Summary
- Added `src/server.py` (FastAPI + Uvicorn) with `GET /health`.
- Installed `fastapi` and `uvicorn`; server runs at `http://localhost:3000`.
- Frontend uses Vite dev proxy; `HealthCheck` now calls relative `/health`.
- Mode toggle dispatches `api-mode-changed`; HealthCheck re-pings automatically.
- App shows **Live • OK** when backend is up.

## Current Repo State
- GUI: React+TS (Vite) compiling and rendering.
- ID normalization complete: `ApiNub` + `getId` across `App.tsx` and `History.tsx`.
- HealthCheck and ApiModeToggle synced with custom event.

## Next (Phase 7B — API Routes)
1. `POST /nubs` — accept `{ url, points, tone }`, trigger transcript fetch + summarize, return `{ nub_id }`.
2. `GET /nub/{id}` — return stored nub payload.
3. `GET /nubs` — list recent nubs.
4. `DELETE /nub/{id}` — remove nub.
5. Wire GUI live calls to these endpoints (now pointed at `/nubs`, `/nub/:id`).

## Notes
- Backend currently has CLI logic (`nubber_cli.py`, `src/ingest/get_transcript.py`, `src/summarize/make_nub.py`). API layer will wrap these.
- Dev URLs:
  - Frontend: `http://localhost:5173`
  - Backend: `http://localhost:3000`

---

**Phase:** 7B — API Routes (Scaffold)
**Date:** 2025-11-09
**Owner:** Skaught + Zeke (+ Claude)

## Summary
- Added `src/routes/nubs.py` with `/nubs` POST and `/nubs/{id}` GET endpoints.
- POST now accepts `{ url, points, tone }` and returns `nub_id`.
- GET returns a fully shaped **mock Nub** payload to let the GUI render result view.
- CORS middleware added to `src/server.py` for seamless frontend requests.
- Confirmed full round-trip: GUI → FastAPI → GUI result display.
- Backend now runs with `python -m src.server` under venv; frontend served by `pnpm dev`.

## Next (Phase 7C — Real Processing)
1. Connect POST `/nubs` to existing `get_transcript()` and `make_nub()` functions.
2. Stream progress updates (optional) to the GUI’s Processing screen.
3. Save generated nubs for retrieval via `/nubs/{id}` and listing via `/nubs`.
4. Transition from mock → real summaries.

---

**Phase:** 7C — Real Processing (POST /nubs wired)
**Date:** 2025-11-09
**Owner:** Skaught + Zeke (+ Claude)

## Summary
- Implemented real pipeline in `src/routes/nubs.py`:
  - Calls `get_transcript(url)` → `(transcript, meta)`; uses `meta["duration"]` when present.
  - Calls `make_nub(...)`; falls back gracefully if signature differs.
  - Builds full `Nub` shape and stores in in-memory `NUB_STORE`.
- `POST /nubs` returns real `nub_id`; `GET /nubs/{id}` returns the stored Nub.
- End-to-end flow (GUI → API → GUI) confirmed working in Live mode.

## Next (7D — Persistence & List/Delete)
1. Add `GET /nubs` to list recent items from `NUB_STORE`.
2. Add `DELETE /nubs/{id}` to remove an item.
3. (Optional) Persist `NUB_STORE` to disk (e.g., JSON file) so data survives restarts.

---

**Phase:** 7D — History & Deletion
**Date:** 2025-11-09
**Owner:** Skaught + Zeke (+ Claude)

## Summary
- Added `GET /nubs` returning all saved Nubs (sorted newest-first).
- Added `DELETE /nubs/{id}` removing items from in-memory store.
- Verified both through GUI (History loads, Delete works).
- Full CRUD loop for Nubber MVP now operational.

## Next (7E — Persistence)
1. Save `NUB_STORE` to JSON file on each write and reload at startup.
2. Add lightweight refresh log (snapshot date + count).
3. Prepare for file persistence before we move to progress streaming.
