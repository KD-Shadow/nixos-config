"""
NovelPhoenix provider  –  https://novelphoenix.com

HTML + small AJAX API. Works with curl_cffi Firefox impersonation (see utils).

Endpoints used:
  - hot()      → /ranking
  - latest()   → /latest-release-novels?page=N
  - search()   → /ajax/searchLive?keyword=&type=title|author|both  (JSON, max ~6)
  - info()     → /novel/<slug> + /novel/<slug>/chapters?page=N
  - chapter()  → /novel/<slug>/chapter-N  (HTML, #content)

IDs (raw, before the registry prefixes them):
  novel    "<slug>"                 e.g. "shadow-slave"
  chapter  "<slug>/chapter-<n>"     e.g. "shadow-slave/chapter-12"
"""

import io
import json
import os
import re
import shutil
import subprocess
import threading
from concurrent.futures import ThreadPoolExecutor, as_completed
from urllib.parse import quote

from .base import NovelProvider
from .utils import fetch, fetch_json, fetch_bytes, cached, cache_invalidate, clean_text

BASE = "https://novelphoenix.com"

TTL_HOT    = 300
TTL_LATEST = 120
TTL_SEARCH = 600
TTL_INFO   = 1800
TTL_CHAP   = 86400

# Chapter lists are cached on disk. A 3000-chapter novel is ~33 paced requests
# (~27 s) on a cold open; after the first one, checking page 1 is enough to see
# whether the latest chapter number moved, and only the pages that can hold new
# chapters are fetched.
CHAPTER_CACHE_DIR = os.path.expanduser("~/.cache/quickshell-novel/novelphoenix-chapters")
CHAPTER_PAGE_WORKERS = 4
_list_locks: dict = {}
_list_locks_lock  = threading.Lock()

_prefetching: set = set()
_prefetch_lock = threading.Lock()


def _list_lock(slug: str) -> threading.Lock:
    with _list_locks_lock:
        return _list_locks.setdefault(slug, threading.Lock())


def _start_prefetch(slug: str, fetch_fn, info_key: str):
    """Fill a missing chapter list off the request thread.

    A 3000-chapter novel takes ~30 s on a cold cache, which is longer than the
    panel's HTTP timeout. `/info` therefore returns the chapters it can see in
    the novel page immediately and this worker fills the rest; invalidating the
    info cache lets the panel's next poll pick up the complete list.
    """
    with _prefetch_lock:
        if slug in _prefetching:
            return
        _prefetching.add(slug)

    def run():
        try:
            fetch_fn(slug)
            cache_invalidate(info_key)
        except Exception as e:
            print(f"[novelphoenix] background chapter list failed for {slug}: {e}")
        finally:
            with _prefetch_lock:
                _prefetching.discard(slug)

    threading.Thread(target=run, name=f"npx-chapters-{slug}", daemon=True).start()


def _list_path(slug: str) -> str:
    return os.path.join(CHAPTER_CACHE_DIR, slug.replace("/", "_") + ".json")


def _load_list(slug: str) -> tuple[list, bool]:
    try:
        with open(_list_path(slug)) as f:
            data = json.load(f)
    except (OSError, ValueError):
        return [], False
    if isinstance(data, dict):
        chapters = data.get("chapters")
        return (chapters if isinstance(chapters, list) else [],
                bool(data.get("complete")))
    # Lists written before the complete flag existed were full saves.
    if isinstance(data, list):
        return data, True
    return [], False


def _save_list(slug: str, chapters: list, complete: bool):
    try:
        os.makedirs(CHAPTER_CACHE_DIR, exist_ok=True)
        tmp = _list_path(slug) + ".tmp"
        with open(tmp, "w") as f:
            json.dump({"complete": complete, "chapters": chapters}, f)
        os.replace(tmp, _list_path(slug))
    except OSError as e:
        print(f"[novelphoenix] couldn't save chapter list for {slug}: {e}")


def _chapter_n(c: dict) -> int:
    if "_n" in c:
        return c["_n"]
    m = re.search(r'chapter-(\d+)', str(c.get("id", ""))) \
        or re.match(r'(\d+)', str(c.get("chapter", "")))
    return int(m.group(1)) if m else 10**9


AJAX_HEADERS = {
    "X-Requested-With": "XMLHttpRequest",
    "Accept": "application/json, text/javascript, */*; q=0.01",
}


def _status_text(s: str) -> str:
    s = (s or "").strip().lower()
    if "ongoing" in s:
        return "Ongoing"
    if "complete" in s:
        return "Completed"
    if "hiatus" in s:
        return "Hiatus"
    return ""


def _status_num(n) -> str:
    # searchLive: 0 = ongoing, 1 = completed (observed)
    try:
        n = int(n)
    except Exception:
        return ""
    return "Ongoing" if n == 0 else "Completed" if n == 1 else ""


def _cover(slug: str) -> str:
    return f"{BASE}/server-1/{quote(slug)}.jpg"


def _webp_to_jpeg(body: bytes) -> bytes | None:
    """NovelPhoenix serves WebP bytes under a .jpg URL / image-jpeg header.
    Some Qt builds have no WebP image plugin, so re-encode covers as JPEG."""
    if not (body[:4] == b"RIFF" and body[8:12] == b"WEBP"):
        return None

    try:
        from PIL import Image
        with Image.open(io.BytesIO(body)) as img:
            if img.mode != "RGB":
                img = img.convert("RGB")
            out = io.BytesIO()
            img.save(out, format="JPEG", quality=88, optimize=True)
            return out.getvalue()
    except ImportError:
        pass
    except Exception as e:
        print(f"[novelphoenix] Pillow WebP conversion failed: {e}")

    # Fallbacks for environments without Pillow.
    candidates = []
    if shutil.which("magick"):
        candidates.append(["magick", "webp:-", "jpeg:-"])
    if shutil.which("convert"):
        candidates.append(["convert", "webp:-", "jpeg:-"])
    if shutil.which("ffmpeg"):
        candidates.append(["ffmpeg", "-hide_banner", "-loglevel", "error",
                           "-i", "pipe:0", "-f", "mjpeg", "-q:v", "3", "pipe:1"])
    for cmd in candidates:
        try:
            p = subprocess.run(cmd, input=body, stdout=subprocess.PIPE,
                               stderr=subprocess.DEVNULL, timeout=15)
            if p.returncode == 0 and p.stdout:
                return p.stdout
        except Exception:
            continue
    print("[novelphoenix] could not convert a WebP cover to JPEG")
    return None


class NovelPhoenixProvider(NovelProvider):
    name  = "novelphoenix"
    label = "Novel Phoenix"

    def _key(self, *parts) -> str:
        return f"{self.name}:" + ":".join(str(p) for p in parts)

    @staticmethod
    def _proxy(img_url: str, port: int = 5151) -> str:
        if not img_url:
            return ""
        full = img_url if img_url.startswith("http") else (BASE + img_url if img_url.startswith("/") else BASE + "/" + img_url)
        return f"http://127.0.0.1:{port}/image?url={quote(full, safe='')}"

    @staticmethod
    def _slug_from_href(href: str) -> str:
        # /novel/<slug> or /novel/<slug>/chapter-N
        m = re.search(r"/novel/([^/\"?#]+)", href or "")
        return m.group(1) if m else ""

    # ── NovelProvider interface ───────────────────────────────────────────

    def hot(self) -> list:
        return cached(self._key("hot"), TTL_HOT, self._hot)

    def latest(self, page: int = 1) -> dict:
        return cached(self._key("latest", page), TTL_LATEST, lambda: self._latest(page))

    def search(self, query, genre=None, status="All", page=1) -> dict:
        # The site's live search has no genre/status/page; it returns up to ~6 items.
        return cached(self._key("search", query, genre or "", status or "All", page), TTL_SEARCH,
                      lambda: self._search(query, status))

    def info(self, novel_id: str) -> dict:
        key = self._key("info", novel_id)
        data = cached(key, TTL_INFO, lambda: self._info(novel_id))
        # A partial list is only a placeholder while the prefetch worker runs;
        # don't pin it in memory for the full info TTL.
        if isinstance(data, dict) and data.get("partial"):
            cache_invalidate(key)
        return data

    def chapter(self, chapter_id: str) -> dict:
        return cached(self._key("chapter", chapter_id), TTL_CHAP, lambda: self._chapter(chapter_id))

    def fetch_image(self, url: str) -> tuple[bytes, str]:
        body, ctype = fetch_bytes(url)
        jpeg = _webp_to_jpeg(body)
        if jpeg:
            return jpeg, "image/jpeg"
        return body, ctype

    # ── Lists ─────────────────────────────────────────────────────────────

    def _hot(self) -> list:
        html = fetch(f"{BASE}/ranking")
        return self._parse_ranking(html)

    def _parse_ranking(self, html: str) -> list:
        results, seen = [], set()
        for block in re.split(r'<li class="novel-item">', html)[1:]:
            href_m = re.search(r'href="([^"]*/novel/[^"]+)"', block)
            slug = self._slug_from_href(href_m.group(1) if href_m else "")
            if not slug or slug in seen:
                continue
            seen.add(slug)

            title_m = re.search(r'<h2[^>]*class="[^"]*title[^"]*"[^>]*>[\s\S]*?<a[^>]*>([\s\S]*?)</a>', block)
            img_m   = re.search(r'data-src="([^"]+)"', block) or re.search(r'<img[^>]+src="([^"]+)"', block)
            status_m = re.search(r'<span[^>]*class="[^"]*\bstatus\b[^"]*"[^>]*>([\s\S]*?)</span>', block)

            results.append({
                "id":            slug,
                "title":         clean_text(title_m.group(1)) if title_m else slug.replace("-", " ").title(),
                "image":         self._proxy(img_m.group(1)) if img_m else self._proxy(_cover(slug)),
                "author":        "",
                "latestChapter": "",
                "status":        _status_text(clean_text(status_m.group(1)) if status_m else ""),
            })
        return results

    def _latest(self, page: int) -> dict:
        url = f"{BASE}/latest-release-novels" + (f"?page={page}" if page > 1 else "")
        html = fetch(url)
        results, seen = [], set()
        for block in re.split(r'<li class="novel-item">', html)[1:]:
            # novel link / slug
            href_m = re.search(r'<a[^>]+href="(/novel/[^"/?#]+)"', block)
            slug = self._slug_from_href(href_m.group(1) if href_m else "")
            if not slug or slug in seen:
                continue
            seen.add(slug)

            title_m = re.search(r'<h4[^>]*class="[^"]*novel-title[^"]*"[^>]*>([\s\S]*?)</h4>', block)
            img_m   = re.search(r'data-src="([^"]+)"', block) or re.search(r'<img[^>]+src="([^"]+)"', block)
            chap_m  = re.search(r'<h5[^>]*class="[^"]*chapter-title[^"]*"[^>]*>([\s\S]*?)</h5>', block)

            latest = clean_text(chap_m.group(1)) if chap_m else ""
            results.append({
                "id":            slug,
                "title":         clean_text(title_m.group(1)) if title_m else slug.replace("-", " ").title(),
                "image":         self._proxy(img_m.group(1)) if img_m else self._proxy(_cover(slug)),
                "author":        "",
                "latestChapter": latest,
                "updatedAt":     "",
            })

        # pagination: look for max page number
        pages = [int(x) for x in re.findall(r'latest-release-novels\?page=(\d+)', html)]
        max_page = max(pages) if pages else page
        has_more = page < max_page
        return {"results": results, "hasMore": has_more, "nextPage": page + 1}

    # ── Search ────────────────────────────────────────────────────────────

    def _search(self, query: str, status: str = "All") -> dict:
        if not query:
            return {"results": [], "hasMore": False, "nextPage": 1}
        url = f"{BASE}/ajax/searchLive?keyword={quote(query)}&type=both"
        try:
            data = fetch_json(url, AJAX_HEADERS)
        except Exception:
            # fall back to title-only
            data = fetch_json(f"{BASE}/ajax/searchLive?keyword={quote(query)}&type=title", AJAX_HEADERS)

        items = data.get("data") if isinstance(data, dict) else None
        if not isinstance(items, list):
            items = []

        results = []
        for it in items:
            slug = (it.get("slug") or "").strip()
            if not slug:
                continue
            st = _status_num(it.get("status"))
            if status and status != "All" and st and st != status:
                continue
            title = clean_text(it.get("title") or "") or slug.replace("-", " ").title()
            total = it.get("total_chapter")
            latest = f"Chapter {total}" if total else ""
            results.append({
                "id":            slug,
                "title":         title,
                "image":         self._proxy(_cover(slug)),
                "author":        "",
                "latestChapter": latest,
                "status":        st,
            })

        # Live search is not paginated and caps at ~6 results.
        return {"results": results, "hasMore": False, "nextPage": 1}

    # ── Detail + chapter list ─────────────────────────────────────────────

    def _info(self, slug: str) -> dict:
        html = fetch(f"{BASE}/novel/{quote(slug)}")

        title_m = re.search(r'<h1[^>]*class="[^"]*novel-title[^"]*"[^>]*>([\s\S]*?)</h1>', html)
        if not title_m:
            title_m = re.search(r'<h1[^>]*>([\s\S]*?)</h1>', html)
        title = clean_text(title_m.group(1)) if title_m else slug.replace("-", " ").title()

        # cover
        og_img = re.search(r'<meta[^>]+property="og:image"[^>]+content="([^"]+)"', html)
        image = og_img.group(1) if og_img else _cover(slug)

        # author
        author_m = re.search(r'<a[^>]+href="[^"]*/author/[^"]*"[^>]*>([\s\S]*?)</a>', html)
        author = clean_text(author_m.group(1)) if author_m else ""

        # status
        status_m = re.search(r'<strong[^>]*class="[^"]*(?:ongoing|completed|hiatus)[^"]*"[^>]*>([\s\S]*?)</strong>', html)
        status = _status_text(clean_text(status_m.group(1)) if status_m else "")

        # genres – skip the /genre-all nav links ("Browse", "Latest Novels", …)
        genres = []
        for gm in re.finditer(r'href="([^"]*/genre-[^"]*)"[^>]*>([\s\S]*?)</a>', html):
            if "/genre-all/" in gm.group(1):
                continue
            g = clean_text(gm.group(2))
            if g and g.lower() not in ("genres", "genre") and g not in genres:
                genres.append(g)

        # description
        desc_m = re.search(r'<div[^>]*class="[^"]*summary[^"]*"[^>]*>[\s\S]*?<div[^>]*class="[^"]*content[^"]*"[^>]*>([\s\S]*?)</div>', html)
        description = ""
        if desc_m:
            paras = [clean_text(p) for p in re.findall(r'<p[^>]*>([\s\S]*?)</p>', desc_m.group(1))]
            description = "\n\n".join(p for p in paras if p)
            if not description:
                description = clean_text(desc_m.group(1))
        if not description:
            og_desc = re.search(r'<meta[^>]+property="og:description"[^>]+content="([^"]*)"', html)
            description = clean_text(og_desc.group(1)) if og_desc else ""

        cached_list, cache_complete = _load_list(slug)
        if cached_list and cache_complete:
            chapters = self._finish_chapters(cached_list)
            partial  = False
        else:
            # Return what the novel page already links to (chapter 1) plus any
            # partial cache instead of blocking for the full chapter list.
            chapters = self._seed_chapters(html, slug, cached_list)
            partial  = True
            _start_prefetch(slug, self._fetch_chapters, self._key("info", slug))

        return {
            "id":          slug,
            "title":       title,
            "description": description,
            "status":      status,
            "author":      author,
            "image":       self._proxy(image),
            "genres":      genres,
            "chapters":    chapters,
            "partial":     partial,
        }

    def _seed_chapters(self, html: str, slug: str, cached_list: list) -> list:
        chapters = [dict(c) for c in cached_list]
        for m in re.finditer(r'href="(/novel/[^"]+/chapter-(\d+)[^"]*)"', html):
            num = m.group(2)
            chapters.append({
                "id":      f"{slug}/chapter-{num}",
                "title":   f"Chapter {num}",
                "chapter": num,
                "_n":      int(num),
            })
        return self._finish_chapters(chapters)

    def _parse_chapters_page(self, html: str, slug: str) -> list:
        chapters = []
        for m in re.finditer(
                r'<a[^>]+href="(/novel/[^"]+/chapter-(\d+)[^"]*)"[^>]*>([\s\S]*?)</a>',
                html):
            num, inner = m.group(2), m.group(3)
            cid = f"{slug}/chapter-{num}"

            # Prefer strong.chapter-title, then the class directly, then text.
            title_m = re.search(
                r'<strong[^>]*class="[^"]*chapter-title[^"]*"[^>]*>([\s\S]*?)</strong>',
                inner)
            if not title_m:
                title_m = re.search(
                    r'class="[^"]*chapter-title[^"]*"[^>]*>([\s\S]*?)<', inner)
            title = clean_text(title_m.group(1)) if title_m else ""
            if not title:
                title = clean_text(inner)
            if not title:
                title = f"Chapter {num}"

            chapters.append({
                "id":      cid,
                "title":   title,
                "chapter": num,
                "_n":      int(num),
            })
        return chapters

    @staticmethod
    def _finish_chapters(chapters: list) -> list:
        seen, out = set(), []
        for c in chapters:
            cid = c.get("id", "")
            if not cid or cid in seen:
                continue
            seen.add(cid)
            c["_n"] = _chapter_n(c)
            out.append(c)
        out.sort(key=lambda c: (c.get("_n", 10**9), c.get("id", "")))
        for c in out:
            c.pop("_n", None)
        return out

    def _download_chapters_page(self, slug: str, page: int) -> list:
        # `sort=asc` makes page 1 fast (the bare URL can take ~25 s on the
        # site). It does not change which chapters a page contains.
        url = f"{BASE}/novel/{quote(slug)}/chapters?page={page}&sort=asc"
        return self._parse_chapters_page(fetch(url), slug)

    def _fetch_chapters(self, slug: str) -> list:
        with _list_lock(slug):
            cached_list, cache_complete = _load_list(slug)

            try:
                first_html = fetch(f"{BASE}/novel/{quote(slug)}/chapters?page=1&sort=asc")
            except Exception:
                if cached_list:
                    print(f"[novelphoenix] chapter list refresh failed for {slug}; using cache")
                    return self._finish_chapters(cached_list)
                raise

            first_page = self._parse_chapters_page(first_html, slug)
            pages = [int(x) for x in re.findall(r'chapters\?page=(\d+)', first_html)]
            max_page = max(pages) if pages else 1
            latest_n = max((c["_n"] for c in first_page), default=0)
            cached_max = max((_chapter_n(c) for c in cached_list), default=0)

            # No new chapter number and a known-complete cache: nothing to do.
            if cached_list and cache_complete and cached_max >= latest_n:
                return self._finish_chapters(cached_list)

            chapters = cached_list + first_page

            # Page 1 is the oldest chapters plus a "latest chapter" shortcut.
            # Derive the real page size so a refresh can start at the page that
            # can contain the first new chapter.
            nums = sorted({c["_n"] for c in first_page})
            if len(nums) > 1 and nums[-1] == latest_n:
                nums = nums[:-1]
            page_size = max(len(nums), 1)

            start_page = 1
            if cached_list and cache_complete:
                start_page = max(1, cached_max // page_size + 1)

            # Fetch pages concurrently, but `fetch()` still spaces every start
            # by PAGE_INTERVAL so the site's per-IP rate limit is respected.
            # This overlaps the site's latency instead of adding it up.
            want = list(range(max(start_page, 2), min(max_page, 200) + 1))
            partial = False
            fetched: dict = {}
            if want:
                with ThreadPoolExecutor(max_workers=CHAPTER_PAGE_WORKERS) as ex:
                    futs = {ex.submit(self._download_chapters_page, slug, p): p for p in want}
                    for fut in as_completed(futs):
                        page = futs[fut]
                        try:
                            fetched[page] = fut.result()
                        except Exception as e:
                            print(f"[novelphoenix] chapter list for {slug} stopped at "
                                  f"page {page}/{max_page}: {e}")
                            partial = True
            for page in sorted(fetched):
                chapters.extend(fetched[page])

            result = self._finish_chapters(chapters)
            # A partial page-1 list still contains the latest-chapter shortcut;
            # marking that complete would never backfill the missing middle.
            # Keep a previous complete cache, or save a partial one only when
            # there is nothing better to show next time.
            if not partial:
                _save_list(slug, result, True)
            elif not cache_complete:
                _save_list(slug, result, False)
            return result

    # ── Chapter content ───────────────────────────────────────────────────

    def _chapter(self, chapter_id: str) -> dict:
        # chapter_id is "<slug>/chapter-<n>"
        slug, _, chap = chapter_id.partition("/")
        if not slug or not chap:
            raise ValueError(f"Invalid chapter id: {chapter_id}")
        chap = chap.strip("/")
        # ensure it looks like chapter-N
        if not chap.startswith("chapter-"):
            # accept bare number
            if chap.isdigit():
                chap = f"chapter-{chap}"
            else:
                chap = f"chapter-{chap}"

        url = f"{BASE}/novel/{quote(slug)}/{quote(chap)}"
        html = fetch(url)

        # title
        title_m = re.search(r'<span[^>]*class="[^"]*chapter-title[^"]*"[^>]*>([\s\S]*?)</span>', html)
        if not title_m:
            title_m = re.search(r'<h1[^>]*>([\s\S]*?)</h1>', html)
        title = clean_text(title_m.group(1)) if title_m else chap.replace("-", " ").title()

        # content
        content_m = re.search(r'<div[^>]+id="content"[^>]*>([\s\S]*?)</div>\s*(?:<div|<!--|<section|<script|<style|<div class="chapternav"|$)', html)
        if not content_m:
            # fallback: greedy until next known marker
            content_m = re.search(r'<div[^>]+id="content"[^>]*>([\s\S]*?)</div>', html)
        body = content_m.group(1) if content_m else ""

        # remove ad/script/style blocks
        body = re.sub(r'<script[\s\S]*?</script>', ' ', body, flags=re.I)
        body = re.sub(r'<style[\s\S]*?</style>', ' ', body, flags=re.I)
        body = re.sub(r'<div[^>]*class="[^"]*(?:ads?|advert|adsbygoogle)[^"]*"[^>]*>[\s\S]*?</div>', ' ', body, flags=re.I)
        body = re.sub(r'<ins[\s\S]*?</ins>', ' ', body, flags=re.I)

        paragraphs = [clean_text(p) for p in re.findall(r'<p[^>]*>([\s\S]*?)</p>', body)]
        paragraphs = [p for p in paragraphs if p]
        if not paragraphs and body:
            # line-break fallback
            body2 = re.sub(r'<br\s*/?>', '\n', body)
            paragraphs = [clean_text(x) for x in body2.split('\n') if clean_text(x)]
        if not paragraphs:
            paragraphs = ["This chapter is unavailable on NovelPhoenix."]

        # prev/next – anchors carry rel="prev|next"; disabled ones use javascript:;
        nav = {}
        for a in re.finditer(r'<a\b([^>]*)>', html, re.I):
            attrs = a.group(1)
            rel_m = re.search(r'\brel="(prev|next)"', attrs, re.I)
            if not rel_m:
                continue
            href_m = re.search(r'\bhref="([^"]*)"', attrs, re.I)
            href = href_m.group(1).strip() if href_m else ""
            if not href or href.lower().startswith("javascript"):
                nav[rel_m.group(1).lower()] = ""
                continue
            mm = re.search(r'/novel/([^/\"?#]+)/(chapter-[^/\"?#]+)', href)
            nav[rel_m.group(1).lower()] = f"{mm.group(1)}/{mm.group(2)}" if mm else ""

        prev_id = nav.get("prev", "")
        next_id = nav.get("next", "")

        return {
            "id":         chapter_id,
            "title":      title,
            "paragraphs": paragraphs,
            "wordCount":  sum(len(p.split()) for p in paragraphs),
            "prevId":     prev_id,
            "nextId":     next_id,
        }
