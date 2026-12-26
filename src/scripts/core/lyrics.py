#!/usr/bin/env python3
"""meander-core lyrics: synced lyrics for the playing track.

    find --title T --artist A [--album B] [--length MPRIS_LENGTH]
    file PATH        a local LRC, enhanced LRC, YRC or word-timed JSON file

Prints [{"time": s, "text": "...", "words": [{"time", "endTime", "text"}]}], or
[] when nothing is found. As upstream's core does, NetEase and LRCLIB are asked
at once: word-timed lyrics from either, or line-timed ones from LRCLIB, answer
as soon as they arrive, and NetEase's line-timed lyrics are the fallback.
"""
import json
import math
import os
import queue
import re
import sys
import threading
import urllib.parse
import urllib.request

NETEASE = "https://music.163.com"
NETEASE_HEADERS = {"Referer": "https://music.163.com", "User-Agent": "Mozilla/5.0"}
LRCLIB = "https://lrclib.net/api"
LRCLIB_HEADERS = {"Lrclib-Client": "meander-shell", "User-Agent": "meander-shell"}
TIMEOUT_S = 15
MIN_SCORE = 55.0
OTHER_VERSION_PENALTY = 30.0


def trim(s):
    return s.strip().strip("\ufeff").strip()


# ------------------------------------------------------------------ formats
STAMP = r"([0-9]{1,2}):([0-9]{1,2}(?:\.[0-9]{1,3})?)"
YRC_LINE = re.compile(r"^\[([0-9]+),([0-9]+)\](.*)$")
LRC_LINE = re.compile(r"^\[" + STAMP + r"\](.*)$")
YRC_WORD = re.compile(r"\(([0-9]+),([0-9]+)(?:,[0-9]+)?\)([^(\[\n\r]*)")
KRC_WORD = re.compile(r"<([0-9]+),([0-9]+)>([^<]*)")
WORD_TAGS = re.compile(r"\([0-9]+,[0-9]+(?:,[0-9]+)?\)|<[0-9]+,[0-9]+>")
LRC_WORD = re.compile("<" + STAMP + r">\s*([^<]*)")
LRC_WORD_TAG = re.compile("<" + STAMP + ">")
LRC_TIME = re.compile(r"\[" + STAMP + r"\]")


def seconds(m, s):
    return int(m) * 60 + float(s)


def line(time, text, words=()):
    return {"time": time, "text": text, "words": list(words)}


def ordered(lines):
    return sorted(lines, key=lambda l: l["time"])


def tagged_words(pattern, content, start):
    out = []
    for at, dur, text in pattern.findall(content):
        if not text:
            continue
        at, dur = int(at) / 1000.0, int(dur) / 1000.0
        if at < start:
            at += start
        out.append({"time": at, "endTime": at + (dur if dur > 0 else 0.25), "text": text})
    return out


def parse_yrc(text):
    """NetEase's [start,dur](start,dur,0)word and <start,dur>word."""
    out, timed = [], False
    for raw in text.split("\n"):
        s = trim(raw)
        m = YRC_LINE.match(s)
        if m:
            start, content = int(m.group(1)) / 1000.0, m.group(3)
        else:
            m = LRC_LINE.match(s)
            if not m:
                continue
            start, content = seconds(m.group(1), m.group(2)), m.group(3)
        words = tagged_words(YRC_WORD, content, start) or tagged_words(KRC_WORD, content, start)
        clean = trim(WORD_TAGS.sub("", content)) or trim("".join(w["text"] for w in words))
        if words or clean:
            timed = timed or bool(words)
            out.append(line(start, clean, words))
    return ordered(out) if timed else None


def parse_enhanced(text):
    """LRC with <mm:ss.xx> before its words."""
    out, timed = [], False
    for raw in text.split("\n"):
        m = LRC_LINE.match(trim(raw))
        if not m:
            continue
        content = trim(m.group(3))
        words = [{"time": seconds(a, b), "endTime": seconds(a, b) + 0.3, "text": trim(t)}
                 for a, b, t in LRC_WORD.findall(content) if trim(t)]
        for a, b in zip(words, words[1:]):
            a["endTime"] = b["time"]
        if words:
            timed = True
            content = trim(re.sub(r"\s+", " ", LRC_WORD_TAG.sub(" ", content)))
        out.append(line(seconds(m.group(1), m.group(2)), content, words))
    return ordered(out) if timed else None


def number(v, default=0.0):
    try:
        f = float(v)
        return f if math.isfinite(f) else default
    except (TypeError, ValueError):
        return default


def ms_or_s(v):
    f = number(v)
    return f / 1000.0 if f > 1000 else f


def start_of(o, default):
    if "time" in o:
        return number(o["time"])
    for key in ("start_ms", "startTime"):
        if key in o:
            return number(o[key]) / 1000.0
    return ms_or_s(o["start"]) if "start" in o else default


def parse_json(data):
    if isinstance(data, dict):
        data = data.get("lines") or data.get("lyrics") or data.get("sync")
    if not isinstance(data, list):
        return None
    out, timed = [], False
    for item in data:
        if not isinstance(item, dict):
            continue
        start = start_of(item, 0.0)
        words = []
        listed = item.get("words") or item.get("syllables")
        for w in listed if isinstance(listed, list) else []:
            if not isinstance(w, dict):
                continue
            at = start_of(w, start)
            if "endTime" in w:
                end = ms_or_s(w["endTime"])
            elif "end_ms" in w:
                end = number(w["end_ms"]) / 1000.0
            elif "duration" in w:
                end = at + ms_or_s(w["duration"])
            else:
                end = at + 0.3
            text = str(w.get("text", w.get("word", "")) or "")
            if text:
                words.append({"time": at, "endTime": end, "text": text})
        for a, b in zip(words, words[1:]):
            if a["endTime"] <= a["time"]:
                a["endTime"] = b["time"]
        text = str(item.get("text") or item.get("line") or "") or trim(" ".join(w["text"] for w in words))
        if words or text:
            timed = timed or bool(words)
            out.append(line(start or (words[0]["time"] if words else 0.0), text, words))
    return ordered(out) if timed else None


def parse_words(raw):
    """Word-timed lyrics in any of the formats, or None."""
    if isinstance(raw, str):
        s = trim(raw)
        found = parse_yrc(raw)
        if not found and s[:1] in ("{", "["):
            try:
                found = parse_json(json.loads(s))
            except ValueError:
                pass
        return found or parse_enhanced(raw)
    return parse_json(raw) if raw else None


def parse_lrc(text):
    out = []
    for raw in text.split("\n"):
        s = trim(raw)
        words = trim(LRC_TIME.sub("", s))
        out += [line(seconds(a, b), words) for a, b in LRC_TIME.findall(s)]
    return ordered(out)


# ----------------------------------------------------------------- matching
EXTENSION = re.compile(r"\.(?:mp3|flac|wav|m4a|ogg|aac|wma|opus)$", re.I)
QUOTES = re.compile("[\u2018\u2019\u201a\u201b\u2032\u2035]")
RELEASE_TAG = re.compile(r"\s*[(\[{](?:feat\.?|ft\.?|with|official|video|audio|lyrics?|(?:[0-9]{4}\s+)?remaster(?:ed)?"
                         r"|deluxe|version|live|radio\s*edit|explicit|clean|bonus|mono|stereo)[^)\]}]*[)\]}]", re.I)
VIDEO_SUFFIX = re.compile(r"\s*[-–—|/]\s*(?:official(?:\s+music)?\s+video|lyrics?\s+video|audio|visualizer|mv)\s*$", re.I)
REMASTER_SUFFIX = re.compile(r"\s+[-–—]\s+(?:[0-9]{4}\s+)?remaster(?:ed)?(?:\s+[0-9]{4})?(?:\s+version)?\s*$", re.I)
TRAILING_SEPARATOR = re.compile(r"\s*[-–—|/]\s*$")
BAND_PREFIX = re.compile(r"^(?:группа|виа|the\s+band)\s+", re.I)
DASH = re.compile(r"\s*[-–—]\s*")
OTHER_VERSION = re.compile(r"\b(?:live|en vivo|ao vivo|en directo|unplugged|acoustic|ac[uú]stic[oa]|remix(?:ed)?|mix|sped up"
                           r"|speed up|slowed|nightcore|karaoke|instrumental|off vocal)\b|现场|ライブ|カラオケ", re.I)


def clean(s):
    s = QUOTES.sub("'", EXTENSION.sub("", s))
    for pattern in (RELEASE_TAG, VIDEO_SUFFIX, REMASTER_SUFFIX, TRAILING_SEPARATOR, BAND_PREFIX):
        s = pattern.sub("", s)
    return trim(re.sub(r"\s{2,}", " ", s))


def normalize(s):
    return trim(re.sub(r"\s+", " ", re.sub("[\u201c\u201d\"']", "", clean(s).lower())))


def split_compound(s):
    parts = DASH.split(clean(s))
    if len(parts) >= 2 and trim(parts[0]) and trim(parts[1]):
        return clean(parts[0]), clean(" - ".join(parts[1:]))
    return None


class Track:
    def __init__(self, title="", artist="", album="", length=0.0):
        self.raw_title, self.raw_artist = title, artist
        self.title = clean(title) or title
        self.artist, self.album = clean(artist), clean(album)
        n = number(length)
        # MPRIS says microseconds; some players send milliseconds or seconds.
        self.duration = 0.0 if n <= 0 else n / 1e6 if n >= 1e6 else n / 1000.0 if n > 1000 else n


def is_other_version(title, album, track):
    playing = {m.lower() for m in OTHER_VERSION.findall("%s %s" % (track.raw_title, track.album))}
    return any(m.lower() not in playing for m in OTHER_VERSION.findall("%s %s" % (title, album)))


def score_pair(title, artist, want_title, want_artist):
    def part(have, want, full):
        if have and have == want:
            return full
        return 18.0 if have and want and (have in want or want in have) else 0.0
    want_t, want_a = normalize(want_title), normalize(want_artist)
    ts, ars = part(normalize(title), want_t, 40.0), part(normalize(artist), want_a, 35.0)
    if (want_a and ars < 18) or (want_t and ts < 18):
        return -100.0
    return ts + ars


def score_names(title, artist, track):
    best = score_pair(title, artist, track.title, track.artist)
    both = split_compound(track.title)
    if both:
        best = max(best, score_pair(title, artist, both[1], both[0]), score_pair(title, artist, both[0], both[1]))
    return best


def score_duration(have, want):
    if have <= 0 or want <= 0:
        return 0.0
    diff = abs(have - want)
    for limit, score in ((1.5, 28.0), (3.0, 18.0), (6.0, 8.0)):
        if diff <= limit:
            return score
    return -40.0 if diff > 15 else -diff


def text(item, *keys):
    for k in keys:
        if item.get(k):
            return item[k] if isinstance(item[k], str) else ""
    return ""


def best_of(items, score):
    best, best_score = None, MIN_SCORE
    for item in items if isinstance(items, list) else []:
        if isinstance(item, dict):
            s = score(item)
            if s > best_score or (best is None and s >= MIN_SCORE):
                best, best_score = item, s
    return best


def best_lrclib(items, track):
    def score(item):
        if item.get("instrumental"):
            return -50.0
        title, album = text(item, "trackName", "name"), text(item, "albumName")
        s = score_names(title, text(item, "artistName"), track)
        if s < 0:
            return s
        if normalize(album) and normalize(album) == normalize(track.album):
            s += 12
        s += score_duration(number(item.get("duration")), track.duration)
        s += 20 if trim(text(item, "syncedLyrics")) else 2 if trim(text(item, "plainLyrics")) else 0
        s += 8 if item.get("hasWordSync") else 0
        return s - (OTHER_VERSION_PENALTY if is_other_version(title, album, track) else 0)
    return best_of(items, score)


def best_netease(songs, track):
    def score(song):
        artists = song.get("ar") or song.get("artists") or [{}]
        artist = text(artists[0], "name") if isinstance(artists[0], dict) else ""
        s = score_names(text(song, "name"), artist, track)
        if s < 0:
            return s
        s += score_duration(number(song.get("dt") or song.get("duration")) / 1000.0, track.duration)
        album = song.get("al") or song.get("album") or {}
        album = text(album, "name") if isinstance(album, dict) else ""
        return s - (OTHER_VERSION_PENALTY if is_other_version(text(song, "name"), album, track) else 0)
    return best_of(songs, score)


def lrclib_queries(track):
    q = ["%s %s" % (track.artist, track.title), "%s %s" % (track.title, track.artist), track.title]
    both = split_compound(track.title)
    if both:
        q += ["%s %s" % both, "%s %s" % both[::-1], both[1], both[0]]
    q += ["%s %s" % (track.raw_artist, track.raw_title), track.raw_title]
    return list(dict.fromkeys(trim(x) for x in q if trim(x)))


# ------------------------------------------------------------------ sources
def get(url, headers):
    try:
        with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=TIMEOUT_S) as r:
            return json.loads(r.read())
    except (OSError, ValueError):
        return None


def encode(params):
    return urllib.parse.urlencode(params, quote_via=urllib.parse.quote)


def netease(track):
    """-> (found, fallback)"""
    q = trim("%s %s" % (track.artist, track.title)) or track.title
    for path, params in (("/api/cloudsearch/pc", {"s": q, "type": 1, "limit": 8, "offset": 0}),
                         ("/api/search/get/web", {"csrf_token": "", "hlpretag": "", "hlposttag": "", "s": q,
                                                  "type": 1, "offset": 0, "total": "true", "limit": 8})):
        reply = get("%s%s?%s" % (NETEASE, path, encode(params)), NETEASE_HEADERS)
        result = reply.get("result") if isinstance(reply, dict) else None
        song = best_netease(result.get("songs") if isinstance(result, dict) else None, track)
        if not song or not song.get("id"):
            continue
        reply = get("%s/api/song/lyric?%s" % (NETEASE, encode({"id": song["id"], "lv": 1, "kv": 1, "tv": -1, "yv": 1})),
                    NETEASE_HEADERS) or {}

        def lyric(key):
            v = reply.get(key)
            return v.get("lyric") if isinstance(v, dict) else None
        word = parse_words(lyric("yrc")) or parse_words(lyric("klyric"))
        if word:
            return word, None
        plain = lyric("lrc")
        return None, parse_lrc(plain) if isinstance(plain, str) else None
    return None, None


def lrclib_lines(record):
    if not isinstance(record, dict):
        return None
    file = record.get("lyricsfile") or record.get("lyricsFile") or record.get("lyrics_file")
    synced = record.get("syncedLyrics")
    found = parse_words(file) or parse_words(synced)
    return found or (parse_lrc(synced) if isinstance(synced, str) else None)


def lrclib(track):
    if track.artist and track.title:
        params = {"track_name": track.title, "artist_name": track.artist}
        if track.duration > 1:
            params["duration"] = round(track.duration)
        found = lrclib_lines(get("%s/get?%s" % (LRCLIB, encode(params)), LRCLIB_HEADERS))
        if found:
            return found, None
    for q in lrclib_queries(track):
        best = best_lrclib(get("%s/search?%s" % (LRCLIB, encode({"q": q})), LRCLIB_HEADERS), track)
        found = lrclib_lines(best)
        if found:
            return found, None
    return None, None


def find(track):
    done = queue.Queue()

    def worker(source):
        try:
            done.put(source(track))
        except Exception as e:  # a source's odd reply must not lose the other's
            print("meander-core: %s: %s" % (source.__name__, e), file=sys.stderr)
            done.put((None, None))
    for source in (netease, lrclib):
        threading.Thread(target=worker, args=(source,), daemon=True).start()
    fallback = None
    for _ in range(2):
        found, other = done.get()
        if found:
            return found
        fallback = fallback or other
    return fallback or []


def main(argv):
    if len(argv) == 2 and argv[0] == "file":
        try:
            with open(argv[1], encoding="utf-8", errors="replace") as f:
                content = f.read()
        except OSError as e:
            print("meander-core: cannot read %s: %s" % (argv[1], e.strerror), file=sys.stderr)
            return 1
        lines = parse_words(content) or parse_lrc(content)
    elif argv and argv[0] == "find" and len(argv) % 2 == 1:
        opts = dict(zip(argv[1::2], argv[2::2]))
        if set(opts) - {"--title", "--artist", "--album", "--length"}:
            print(__doc__, file=sys.stderr)
            return 2
        lines = find(Track(opts.get("--title", ""), opts.get("--artist", ""), opts.get("--album", ""), opts.get("--length", 0)))
    else:
        print(__doc__, file=sys.stderr)
        return 2
    print(json.dumps(lines, ensure_ascii=False), flush=True)
    # Not waiting for the slower source's request.
    os._exit(0)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
