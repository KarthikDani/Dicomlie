"""Benchmark dicomlie against public scans. See bench/README.md.

Usage: python bench/bench.py [--program ./dicomlie] [--data DIR] [--write bench/RESULTS.md]
"""
import argparse, collections, copy, http.client, io, json, os, re, shutil, subprocess, sys, tempfile, threading, time, warnings
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from pathlib import Path

import numpy as np
import pydicom

warnings.filterwarnings("ignore")
HERE = Path(__file__).resolve().parent
CHECKS = ["slice_spacing", "field_of_view", "exposure"]


# ---- Download: headers only, straight from the public bucket ----

local = threading.local()


def get(host, path, last_byte=None):
    """Reads from the bucket, keeping one connection open per thread and waiting out short dropouts."""
    for attempt in range(7):
        try:
            if getattr(local, "host", None) != host:
                local.host, local.link = host, http.client.HTTPSConnection(host, timeout=20)
            local.link.request("GET", path, headers={"Range": f"bytes=0-{last_byte}"} if last_byte else {})
            r = local.link.getresponse()
            body = r.read()
            if r.status not in (200, 206):
                raise OSError(f"HTTP {r.status} for {path}")
            return body
        except (OSError, http.client.HTTPException):
            local.host = None
            if attempt == 6:
                raise
            time.sleep(2 ** attempt)


def whole_header(data):
    """True if `data` reaches the pixel data, so no header tag is cut off."""
    f = io.BytesIO(data)
    try:
        pydicom.dcmread(f, stop_before_pixels=True)
    except Exception:
        return False
    return data[f.tell():f.tell() + 4] == b"\xe0\x7f\x10\x00"


def fetch_file(job):
    host, key, target = job
    for last_byte in (32767, 262143, None):
        data = get(host, f"/{key}", last_byte)
        if last_byte is None or whole_header(data):
            break
    target.write_bytes(data)


def fetch_series(job):
    s, data, pool = job
    if (data / s["id"]).is_dir():
        return
    host = f"{s['bucket']}.s3.amazonaws.com"
    keys = re.findall(r"<Key>([^<]+\.dcm)</Key>", get(host, f"/?list-type=2&prefix={s['id']}/").decode())
    if len(keys) != s["files"]:
        sys.exit(f"{s['id']}: expected {s['files']} files, the bucket lists {len(keys)}")
    part = data / (s["id"] + ".part")
    part.mkdir(parents=True, exist_ok=True)
    list(pool.map(fetch_file, [(host, k, part / Path(k).name) for k in keys]))
    # Renamed only once complete, so an interrupted run can resume.
    part.rename(data / s["id"])


def download(all_series, data):
    with ThreadPoolExecutor(48) as files, ThreadPoolExecutor(6) as series:
        list(series.map(fetch_series, [(s, data, files) for s in all_series]))


# ---- A second implementation of the rules, sharing no code with dicomlie ----

def number(d, name):
    try:
        return float(d.get(name))
    except (TypeError, ValueError):
        return None


def vector(d, name, n):
    try:
        v = [float(x) for x in d.get(name)]
    except (TypeError, ValueError):
        return None
    return v if len(v) == n else None


def load(folder):
    return [pydicom.dcmread(f, stop_before_pixels=True) for f in sorted(Path(folder).iterdir())]


def slice_spacing(ds):
    if all("LOCALIZER" in (d.get("ImageType") or []) for d in ds):
        return "skip", "scout"
    position = [vector(d, "ImagePositionPatient", 3) for d in ds]
    orientation = [vector(d, "ImageOrientationPatient", 6) for d in ds]
    if None in position or None in orientation:
        return "warn", "no positions"
    o = np.array(orientation)
    if np.abs(o - o[0]).max() > 0.001:
        return "warn", "several directions"
    z = np.sort(np.array(position) @ np.cross(o[0][:3], o[0][3:]))
    groups = np.split(z, np.where(np.diff(z) > 0.01)[0] + 1)
    repeats = {len(g) for g in groups}
    if len(ds) < 2:
        return "skip", "one slice"
    if len(repeats) > 1:
        return "fail", "some positions duplicated"
    if len(groups) == 1:
        return "warn", "one position"
    gaps = np.diff([g[0] for g in groups])
    limit = max(0.01, 0.005 * gaps.min())
    if np.ptp(gaps) > limit:
        return "fail", "uneven gaps"
    claimed = number(ds[0], "SpacingBetweenSlices")
    if claimed is not None and abs(abs(claimed) - gaps.min()) > limit:
        return "fail", "header disagrees"
    return ("warn", "repeats at every position") if repeats != {1} else ("pass", "even")


def field_of_view(ds):
    seen = False
    for d in ds:
        spacing, diameter, columns = vector(d, "PixelSpacing", 2), number(d, "ReconstructionDiameter"), number(d, "Columns")
        if spacing and diameter and diameter > 0 and columns:
            seen = True
            if abs(columns * spacing[1] / diameter - 1) > 0.02:
                return "warn", "mismatch"
    return ("pass", "match") if seen else ("skip", "no tags")


def exposure(ds):
    seen = False
    for d in ds:
        time_ms, current, stated = (number(d, k) for k in ("ExposureTime", "XRayTubeCurrent", "Exposure"))
        if d.get("Modality") != "CT" or not all(x and x > 0 for x in (time_ms, current, stated)):
            continue
        seen = True
        product, pitch = current * time_ms / 1000, number(d, "SpiralPitchFactor")
        options = [product] + ([product / pitch] if pitch and pitch > 0 else [])
        if all(abs(x - stated) > max(1, 0.1 * stated) for x in options):
            return "info", "mismatch"
    return ("pass", "match") if seen else ("skip", "no tags")


# ---- dicomlie itself ----

def run(program, folder):
    out = subprocess.run([program, "--json", str(folder)], capture_output=True, text=True, timeout=120)
    result = json.loads(out.stdout)
    if len(result["series"]) != 1 or result["unreadable_total"]:
        return ["refused"] * 3
    levels = {c["check"]: c["level"] for c in result["series"][0]["checks"]}
    return [levels[c] for c in CHECKS]


# The name dicomlie prints for each tag, and the name pydicom uses.
TAGS = {
    "instance": "InstanceNumber", "columns": "Columns", "pixel_spacing": "PixelSpacing", "thickness": "SliceThickness",
    "spacing": "SpacingBetweenSlices", "diameter": "ReconstructionDiameter", "time_ms": "ExposureTime",
    "current_ma": "XRayTubeCurrent", "exposure_mas": "Exposure", "pitch": "SpiralPitchFactor",
    "position": "ImagePositionPatient", "orientation": "ImageOrientationPatient",
}


def compare_values(job):
    """Compares every value dicomlie reads from each file with pydicom's: (files, refused, values, present, wrong)."""
    program, folder = job
    files = refused = values = present = 0
    wrong = []
    for path in sorted(Path(folder).iterdir()):
        files += 1
        out = subprocess.run([program, "--tags", str(path)], capture_output=True, text=True, timeout=60).stdout
        if not out.strip():
            refused += 1
            continue
        got = dict((line.split("\t") + [""])[:2] for line in out.strip().splitlines())
        d = pydicom.dcmread(path, stop_before_pixels=True)
        want = {"syntax": str(d.file_meta.TransferSyntaxUID), "series": str(d.SeriesInstanceUID), "modality": str(d.Modality)}
        for name, tag in TAGS.items():
            v = d.get(tag)
            many = isinstance(v, pydicom.multival.MultiValue)
            want[name] = [] if v is None or v == "" else [float(x) for x in (v if many else [v])]
        for name, w in want.items():
            values += 1
            present += w not in ("", [])
            g = got.get(name)
            same = g == w if isinstance(w, str) else g is not None and np.array_equal([float(x) for x in g.split()], w)
            if not same:
                wrong.append((str(path), name, w, g))
    return files, refused, values, present, wrong


def compare(job):
    program, folder, s = job
    ds = load(folder)
    expected = [slice_spacing(ds), field_of_view(ds), exposure(ds)]
    return {**s, "expected": expected, "got": run(program, folder)}


# ---- Planted faults ----

def along(ds):
    o = vector(ds[0], "ImageOrientationPatient", 6)
    normal = np.cross(o[:3], o[3:])
    order = sorted(ds, key=lambda d: float(np.dot(vector(d, "ImagePositionPatient", 3), normal)))
    a, b = (np.array(vector(d, "ImagePositionPatient", 3)) for d in order[:2])
    return order, normal, float(np.dot(b - a, normal))


def drop_inside(ds):
    order, _, _ = along(ds)
    del order[len(order) // 2]
    return order


def drop_end(ds):
    return along(ds)[0][:-1]


def wrong_header(ds):
    _, _, gap = along(ds)
    for d in ds:
        d.SpacingBetweenSlices = f"{gap * 0.8:.6g}"
    return ds


def copy_one(ds):
    return ds + [copy.deepcopy(ds[len(ds) // 2])]


def move_one(ds):
    order, normal, gap = along(ds)
    d = order[len(order) // 2]
    d.ImagePositionPatient = [f"{x:.6g}" for x in np.array(vector(d, "ImagePositionPatient", 3)) + normal * gap * 0.2]
    return order


def resize_pixels(ds):
    for d in ds:
        d.PixelSpacing = [f"{x * 1.1:.6g}" for x in vector(d, "PixelSpacing", 2)]
    return ds


# name: (change, check, level dicomlie must give)
FAULTS = {
    "None (control: file rewritten, values unchanged)": (lambda ds: ds, 0, "pass"),
    "One slice missing from inside the stack": (drop_inside, 0, "fail"),
    "Header spacing 20% too small": (wrong_header, 0, "fail"),
    "One slice duplicated": (copy_one, 0, "fail"),
    "One slice moved by 20% of the gap": (move_one, 0, "fail"),
    "Pixel size 10% too large": (resize_pixels, 1, "warn"),
    "Last slice missing": (drop_end, 0, "fail"),
}


def plant(job):
    program, folder, name = job
    change, check, wanted = FAULTS[name]
    with tempfile.TemporaryDirectory() as tmp:
        for i, d in enumerate(change(load(folder))):
            d.save_as(Path(tmp) / f"{i}.dcm")
        return name, run(program, tmp)[check] == wanted


# ---- Report ----

def report(rows, faults, read, version):
    out = [f"# Benchmark results: {version}", "", "Written by `bench/bench.py`. See [README.md](README.md) for what this does and doesn't show.", ""]
    out += ["## Agreement with a separate implementation", "", "| Set | Series | Files | Manufacturer names | Collections | Verdicts | Agree | Refused | Differ |", "|---|---|---|---|---|---|---|---|---|"]
    for name in ("development", "held-out"):
        r = [x for x in rows if x["set"] == name]
        agree = sum(e[0] == g for x in r for e, g in zip(x["expected"], x["got"]))
        refused = sum(g == "refused" for x in r for g in x["got"])
        out.append(f"| {name} | {len(r)} | {sum(x['files'] for x in r):,} | {len({x['manufacturer'] for x in r})} | {len({x['collection'] for x in r})} | {3 * len(r)} | {agree} | {refused} | {3 * len(r) - agree - refused} |")
    out += ["", "Refused means dicomlie said it can't read the file, for example because it is big-endian."]
    files, refused, values, present = (sum(r[i] for r in read) for i in range(4))
    wrong = sum(len(r[4]) for r in read)
    out += ["", "## Values read, compared with pydicom", "", "| Files compared | Files refused | Values compared | Of which present in the file | Different |", "|---|---|---|---|---|"]
    out.append(f"| {files - refused:,} | {refused} | {values:,} | {present:,} | {wrong} |")
    out += ["", "## Planted faults, held-out scans", "", "| Fault | Scans | Correct result |", "|---|---|---|"]
    for name in FAULTS:
        got = [ok for n, ok in faults if n == name]
        out.append(f"| {name} | {len(got)} | {sum(got)} ({100 * sum(got) / max(1, len(got)):.1f}%) |")
    out += ["", "## What dicomlie said about the unmodified held-out scans", "", "| Check | Level | Reason | CT | MR |", "|---|---|---|---|---|"]
    held = [x for x in rows if x["set"] == "held-out"]
    for i, check in enumerate(CHECKS):
        n = collections.Counter((x["got"][i], x["expected"][i][1], x["modality"]) for x in held)
        for level, reason in sorted({k[:2] for k in n}):
            out.append(f"| {check} | {level} | {reason} | {n[level, reason, 'CT']} | {n[level, reason, 'MR']} |")
    return "\n".join(out) + "\n"


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--program", default=shutil.which("dicomlie") or "./dicomlie")
    p.add_argument("--data", type=Path, default=HERE / "data")
    p.add_argument("--write", type=Path)
    a = p.parse_args()
    program = str(Path(a.program).resolve())
    version = subprocess.run([program, "--version"], capture_output=True, text=True, check=True).stdout.strip()
    series = json.loads((HERE / "series.json").read_text())
    a.data.mkdir(parents=True, exist_ok=True)
    download(series, a.data)
    with ProcessPoolExecutor(min(6, os.cpu_count() or 1)) as pool:
        rows = list(pool.map(compare, [(program, a.data / s["id"], s) for s in series]))
        jobs = []
        for x in rows:
            if x["set"] != "held-out" or x["files"] < 5 or x["expected"][0][0] != "pass":
                continue
            for name, (_, check, _) in FAULTS.items():
                if check == 0 or x["expected"][check][0] == "pass":
                    jobs.append((program, a.data / x["id"], name))
        faults = list(pool.map(plant, jobs))
        read = list(pool.map(compare_values, [(program, a.data / s["id"]) for s in series]))
    text = report(rows, faults, read, version)
    print(text)
    if a.write:
        a.write.write_text(text)
    wrong = [x for x in rows if x["got"][0] != "refused" and [e[0] for e in x["expected"]] != x["got"]]
    for x in wrong:
        print("DISAGREE", x["id"], x["expected"], x["got"])
    missed = [n for n, ok in faults if not ok and n != "Last slice missing"]
    misread = [w for r in read for w in r[4]]
    for w in misread[:20]:
        print("MISREAD", *w)
    if wrong or missed or misread:
        sys.exit(1)


if __name__ == "__main__":
    main()
