#!/usr/bin/env python3
"""Compare EVK1100 object text and linked image text between two compilers."""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "out"
BASE = "4.4.7"
CAND = "4.9.4"
LTO = "4.9.4-lto"
LEVELS = ("O0", "O2", "Os")
TEXT_TYPES = set("Tt")


def image_text(path):
    for line in path.read_text(encoding="latin1").splitlines():
        fields = line.split()
        if fields and fields[0] == ".text":
            return int(fields[1])
    raise SystemExit("no .text in %s" % path)


def objects(path):
    sizes = {}
    for line in path.read_text(encoding="latin1").splitlines():
        if not line.strip():
            continue
        text, rel = line.split(" ", 1)
        sizes[rel] = int(text)
    return sizes


def symbols(path):
    sizes = {}
    for line in path.read_text(encoding="latin1").splitlines():
        fields = line.split()
        if len(fields) < 4 or fields[1] not in TEXT_TYPES:
            continue
        try:
            size = int(fields[3], 16)
        except ValueError:
            continue
        sizes[fields[0]] = size
    return sizes


def delta_rows(base, cand, limit=25, absent_as_zero=False):
    names = sorted(set(base) | set(cand))
    rows = []
    for name in names:
        before = base.get(name)
        after = cand.get(name)
        if before is None or after is None:
            if not absent_as_zero:
                continue
            if before is None:
                before = 0
            if after is None:
                after = 0
        if before == after:
            continue
        rows.append((after - before, name, before, after))
    rows.sort(key=lambda row: (-abs(row[0]), row[1]))
    return rows[:limit]


def level_report(level):
    base_dir = OUT / ("%s-%s" % (BASE, level))
    cand_dir = OUT / ("%s-%s" % (CAND, level))
    for directory in (base_dir, cand_dir):
        if not (directory / "image-size.txt").is_file():
            raise SystemExit("missing build output %s" % directory)
    base_image = image_text(base_dir / "image-size.txt")
    cand_image = image_text(cand_dir / "image-size.txt")
    base_objs = objects(base_dir / "objects.txt")
    cand_objs = objects(cand_dir / "objects.txt")
    lines = []
    lines.append("## %s" % level)
    lines.append("")
    lines.append("| | %s | %s | delta |" % (BASE, CAND))
    lines.append("| --- | ---: | ---: | ---: |")
    lines.append(
        "| Project object `.text` | %d | %d | %+d |"
        % (sum(base_objs.values()), sum(cand_objs.values()),
           sum(cand_objs.values()) - sum(base_objs.values()))
    )
    lines.append(
        "| Linked image `.text` | %d | %d | %+d |"
        % (base_image, cand_image, cand_image - base_image)
    )
    lines.append("")
    lines.append("Project objects whose `.text` changed, largest absolute delta first.")
    lines.append("")
    lines.append("| delta | object | %s | %s |" % (BASE, CAND))
    lines.append("| ---: | --- | ---: | ---: |")
    rows = delta_rows(base_objs, cand_objs)
    if not rows:
        lines.append("| 0 | | | |")
    for delta, name, before, after in rows:
        lines.append("| %+d | `%s` | %d | %d |" % (delta, name, before, after))
    lines.append("")
    lines.append(
        "Linked text symbols that changed. This includes newlib and libgcc, "
        "which each image built with its own compiler."
    )
    lines.append("")
    lines.append("| delta | symbol | %s | %s |" % (BASE, CAND))
    lines.append("| ---: | --- | ---: | ---: |")
    rows = delta_rows(symbols(base_dir / "nm.txt"), symbols(cand_dir / "nm.txt"))
    if not rows:
        lines.append("| 0 | | | |")
    for delta, name, before, after in rows:
        lines.append("| %+d | `%s` | %d | %d |" % (delta, name, before, after))
    lines.append("")
    return lines


def lto_stop(directory):
    log = directory / "build.log"
    if not log.is_file():
        return "the build produced no log and no ELF"
    for line in log.read_text(encoding="latin1", errors="replace").splitlines():
        if "sorry, unimplemented" in line or ": error:" in line:
            return line.strip()
    return "the link did not produce an ELF"


def lto_report(level):
    labels = (BASE, CAND, LTO)
    dirs = {}
    for label in (BASE, CAND):
        directory = OUT / ("%s-%s" % (label, level))
        if not (directory / "image-size.txt").is_file():
            raise SystemExit("missing build output %s" % directory)
        dirs[label] = directory
    lto_dir = OUT / ("%s-%s" % (LTO, level))
    lines = []
    lines.append("## %s" % level)
    lines.append("")
    if not (lto_dir / "image-size.txt").is_file():
        lines.append("`-flto` did not produce a linked image.")
        lines.append("")
        lines.append(lto_stop(lto_dir))
        lines.append("")
        return lines
    dirs[LTO] = lto_dir
    sizes = {label: image_text(dirs[label] / "image-size.txt") for label in labels}
    lines = []
    lines.append("## %s" % level)
    lines.append("")
    lines.append(
        "| | %s | %s | %s -flto | vs %s | vs %s |"
        % (BASE, CAND, CAND, BASE, CAND)
    )
    lines.append("| --- | ---: | ---: | ---: | ---: | ---: |")
    lines.append(
        "| Linked image `.text` | %d | %d | %d | %+d | %+d |"
        % (sizes[BASE], sizes[CAND], sizes[LTO],
           sizes[LTO] - sizes[BASE], sizes[LTO] - sizes[CAND])
    )
    lines.append("")
    lines.append(
        "Linked text symbols that `-flto` changed relative to the GCC 4.9.4 "
        "build at the same `-O` level. A symbol present on only one side "
        "counts as zero on the other, so a function LTO inlined away is visible."
    )
    lines.append("")
    lines.append("| delta | symbol | %s | %s -flto |" % (CAND, CAND))
    lines.append("| ---: | --- | ---: | ---: |")
    rows = delta_rows(
        symbols(dirs[CAND] / "nm.txt"),
        symbols(dirs[LTO] / "nm.txt"),
        absent_as_zero=True,
    )
    if not rows:
        lines.append("| 0 | | | |")
    for delta, name, before, after in rows:
        lines.append("| %+d | `%s` | %d | %d |" % (delta, name, before, after))
    lines.append("")
    return lines


def main():
    body = [
        "# EVK1100 FreeRTOS code size",
        "",
        "ASF 3.43.0 EVK1100 example "
        "`thirdparty/freertos/demo/avr32_uc3_example`, FreeRTOS 7.0.0, "
        "part `uc3a0512`. `-Os` is the example's own setting. `-O0` and "
        "`-O2` are the other two points. A positive delta means the GCC "
        "4.9.4 image emitted more `.text`.",
        "",
    ]
    for level in LEVELS:
        body.extend(level_report(level))
    body.extend([
        "# GCC 4.9.4 with -flto",
        "",
        "`-flto` is added to the C, C++, and link lines of a second GCC 4.9.4 "
        "pass at the same three levels. The linked `.text` is the result. "
        "Slim LTO objects hold bytecode rather than a `.text` section, so "
        "the project object sum is not compared here.",
        "",
    ])
    for level in LEVELS:
        body.extend(lto_report(level))
    report = OUT / "report.md"
    report.write_text("\n".join(body), encoding="utf-8", newline="\n")
    sys.stdout.write(report.read_text(encoding="utf-8"))


if __name__ == "__main__":
    main()
