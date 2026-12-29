# dicomlie

Checks whether DICOM scan headers agree with themselves.

A header viewer prints what a scan claims. dicomlie compares those claims with the slice positions, the image size and the X-ray settings, then shows what an error would do to a measurement:

```text
Series 2: CT, 5 files, Synthetic demo
  FAIL  Slice spacing: header: 1.00 mm, positions: 1.25 mm; volumes using the header are 20.0% too small
  PASS  Field of view: pixel size matches ReconstructionDiameter in 5 slices
  PASS  Exposure: current x time matches the stated mAs in 5 slices
```

> **Research and data quality checks only.** dicomlie is not a medical device.

## Install

Download the file for your system from [Releases](../../releases/latest):

| System | File |
|---|---|
| macOS 15 or newer, Apple silicon or Intel | `dicomlie-VERSION-macos.pkg` |
| Windows 10 or 11, x86-64 (experimental) | `dicomlie-VERSION-windows-x86_64.zip` |
| Linux x86-64 | `dicomlie-VERSION-linux-x86_64.tar.gz` |
| Linux arm64 | `dicomlie-VERSION-linux-arm64.tar.gz` |

The Linux programs are built on Ubuntu 24.04 and may not run on older distributions. The downloads aren't code-signed, so macOS and Windows may warn you. The [manual](manual/dicomlie-manual.pdf) has the steps for each system.

## Use

```sh
dicomlie path/to/scans          # check files or folders
dicomlie --json path/to/scans   # the same results as JSON
dicomlie --tags path/to/scans   # print the technical tags it read
```

The exit code is 0 if nothing was flagged, 1 if something was, and 2 if it could not run.

It works offline, never changes your files, and doesn't store or print patient names. Error messages do include file paths.

## Benchmark

Tested on 305 public CT and MR series (10,311 files) from the [NCI Imaging Data Commons](https://portal.imaging.datacommons.cancer.gov/). 159 of them were held out while the rules were chosen.

**Planted faults:** one known fault was added to a copy of each held-out scan that had passed.

| Planted fault | Caught |
|---|---|
| One slice missing from inside the stack | 108 of 108 |
| Header spacing 20% too small | 108 of 108 |
| One slice duplicated | 108 of 108 |
| One slice moved by 20% of the gap | 108 of 108 |
| Pixel size 10% too large | 65 of 65 |
| **Last slice missing** | **0 of 108:** slice positions can't reveal this |
| No fault (control) | 108 of 108 correctly passed |

**Agreement:** a separate Python implementation of the same rules gave the same verdict 912 times out of 915. dicomlie refused the other 3, all from one series in the unsupported big-endian format.

This shows that dicomlie applies its rules correctly and catches simple, clean faults. It doesn't give a real-world false-alarm rate, because nobody has labelled which public scans are truly faulty, and it isn't clinical validation. See the [full results](bench/RESULTS.md), and the [method, limits and how to rerun it](bench/README.md).

## Use with AI agents

dicomlie has a built-in [MCP](https://modelcontextprotocol.io) server, so Claude and other MCP-compatible assistants can call it as a tool. For Claude Code, install dicomlie, then run:

```sh
claude mcp add --scope user dicomlie -- dicomlie --mcp
```

For Claude Desktop, add this to `claude_desktop_config.json` and restart the app. On Windows and Linux, use the full path to your copy.

```json
{
  "mcpServers": {
    "dicomlie": { "command": "/usr/local/bin/dicomlie", "args": ["--mcp"] }
  }
}
```

Then ask, for example: *"Check the scans in /Users/me/scans/study-01 for header problems."*

| Tool | Input | Returns |
|---|---|---|
| `check_dicom` | `paths`: a list of full paths to files or folders | Every check's level and detail, by series |

The server is read-only. Its results leave out file names, series IDs and patient details, because an assistant may send them to its AI provider. Text from headers is shortened and stripped of unusual characters, but agents should still treat it as data, not instructions. The folder path you type is part of your own message, so avoid paths that contain patient names.

Agents that run shell commands can use `--json` instead. That output **does** include the paths of unreadable files.

## Build

dicomlie is written in [Blood](https://github.com/anomalyco/blood) 0.0.26, a pre-alpha language.

```sh
blood test
blood build --release -o dicomlie
scripts/check_demo.sh ./dicomlie
```

| File | Contents |
|---|---|
| `dicom.blood` | Header parser |
| `checks.blood` | The three checks |
| `main.blood` | Command line and report |
| `agent.blood` | JSON output and MCP server |
| `bench/` | Benchmark on public scans |
| `scripts/` | Packaging, and the generator for the synthetic demo scans |
| `manual/` | Manual source; rebuild with `typst compile manual/manual.typ manual/dicomlie-manual.pdf` |

To release, change `VERSION` in `main.blood` and push to `main`. GitHub Actions builds and tests every system, then publishes only if all of them pass.

## License

[MIT](LICENSE). The downloads also contain code from the Blood standard library; see [`installer/licences/`](installer/licences/).
