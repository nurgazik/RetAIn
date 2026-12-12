"""Configuration from the environment (.env.local is read the same way the PoC does)."""
import os
import pathlib
import secrets
import sys
from zoneinfo import ZoneInfo

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "src"))
from bakeoff import load_env  # noqa: E402

ENV = load_env()  # API keys + any RETAIN_* settings in .env.local
for k, v in ENV.items():
    os.environ.setdefault(k, v)

DB_PATH = pathlib.Path(os.environ.get("RETAIN_DB_PATH") or (ROOT / "data" / "service.db"))
APPLE_BUNDLE_ID = os.environ.get("RETAIN_APPLE_BUNDLE_ID", "com.retain.app")
APPLE_ISSUER = "https://appleid.apple.com"
APPLE_JWKS_URL = "https://appleid.apple.com/auth/keys"
SESSION_SECRET = os.environ.get("RETAIN_SESSION_SECRET") or secrets.token_hex(32)
SESSION_DAYS = int(os.environ.get("RETAIN_SESSION_DAYS", "180"))
DEV_TOKEN = os.environ.get("RETAIN_DEV_TOKEN")  # if set: Bearer <DEV_TOKEN> == the dev user
DAILY_CAP = int(os.environ.get("RETAIN_DAILY_CAP", "30"))
ENGINE_MODE = os.environ.get("RETAIN_ENGINE_MODE", "sentence")  # sentence (founder 2026-09-25) | rewrite (D36)
ENGINE_DEFS = os.environ.get("RETAIN_ENGINE_DEFS", "off") == "on"  # founder 2026-09-28: word-only prompts
MIN_WORDS = int(os.environ.get("RETAIN_MIN_WORDS", "25"))  # a short Reddit comment is still a read
# The user's day (D51): their own timezone (X-Timezone); TZ is the fallback when none is known.
TZ = ZoneInfo(os.environ.get("RETAIN_TZ", "America/Los_Angeles"))
DAY_STARTS_HOUR = 4  # a session past midnight stays in one day (Anki's default)
MAX_CHARS = 24000
# Discover words (D97): the newest labelled pool in data/discover/ (labels-YYYY-MM-DD.json), loaded at startup.
DISCOVER_POOL = pathlib.Path(os.environ.get("RETAIN_DISCOVER_POOL")
                             or (sorted((ROOT / "data" / "discover").glob("labels-*.json")) or [""])[-1])
# The deck card's Origin line (D97, on trial): Wiktionary etymologies for the pool's words.
DISCOVER_ORIGINS = pathlib.Path(os.environ.get("RETAIN_DISCOVER_ORIGINS")
                                or (sorted((ROOT / "data" / "discover").glob("origins-*.json")) or [""])[-1])
# The deck's taste order (D97): the pool's word vectors (BGE via OpenRouter), built by `src/evals recommend embed`.
DISCOVER_VECTORS = pathlib.Path(os.environ.get("RETAIN_DISCOVER_VECTORS")
                                or ROOT / "data" / "discover" / "emb" / "baai__bge-large-en-v1.5.npy")
if not os.environ.get("RETAIN_SESSION_SECRET"):
    print("[warn] RETAIN_SESSION_SECRET not set — sessions won't survive a restart")
