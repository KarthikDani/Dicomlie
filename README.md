# dicomlie

**Finds medical scans whose hidden labels are wrong, before anyone measures from them.**

Free, open source, and works offline on macOS, Windows and Linux.

**[📖 Read the manual (PDF)](manual/dicomlie-manual.pdf)** · **[⬇️ Download dicomlie](../../releases/latest)** · **[📊 See the test results](#how-well-does-it-work)**

> **For research and data quality checks only.** dicomlie is not a medical device. If you have a question about your own scan, ask your doctor or the clinic that made it.

## The problem, in plain words

A CT or MRI scan isn't one picture. It's a stack of pictures, like a sliced loaf of bread. Each picture is called a **slice**.

Every slice file also carries a hidden label, called the **header**. It says things like how far apart the slices are and how big each pixel is. Software needs those numbers to turn pictures into real sizes, such as the volume of a tumour.

**Sometimes the label is wrong, and the pictures still look perfectly normal.**

```text
What the label says:   |  |  |  |  |      slices 1.00 mm apart
Where they really are: |   |   |   |   |  slices 1.25 mm apart
```

Software that trusts this label calculates every volume 20% too small. A 10 mL tumour is reported as 8 mL, and nothing on the screen looks odd.

### Does this really happen?

Yes. In [one published study](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC12548635/), 182 of 985 CT scans of baboon skulls (18.5%) triggered an "inconsistent slice spacing" error when they were opened in a popular imaging program.

Labels can go wrong when scans are exported, converted, anonymized or copied between systems. Slices can also get lost or duplicated along the way.

### Who does it affect?

- **Researchers**, whose measurements can be wrong without any warning.
- **People training medical AI**, whose models learn from the wrong sizes.
- **Anyone who shares or reuses scans**, because the error travels with the files.

## What dicomlie does

Each slice also records its exact position in space. dicomlie compares the label with those positions, and tells you when they disagree:

```text
Series 2: CT, 5 files, Synthetic demo
  FAIL  Slice spacing: header: 1.00 mm, positions: 1.25 mm;
        volumes using the header are 20.0% too small
  PASS  Field of view: pixel size matches ReconstructionDiameter in 5 slices
  PASS  Exposure: current x time matches the stated mAs in 5 slices
```

| It asks | It can find |
|---|---|
| Are the slices as far apart as the label says? | Wrong spacing, missing slices, duplicates |
| Does the pixel size match the width of the scanned area? | Images that were cropped or resized |
| Do the X-ray settings agree with each other? (CT only) | Unusual values, shown as information only |

| Result | Meaning |
|---|---|
| `PASS` | The values agree |
| `WARN` | Something is unusual, but there may be a good reason |
| `FAIL` | The slice positions show a contradiction or a gap. Don't measure from this scan until you know why |
| `INFO` | Worth knowing, but not a sign of an error |
| `SKIP` | This check couldn't run or doesn't apply |

It reads only the labels, not the pictures. It can't tell whether a scan shows an illness, and it doesn't repair files.

## Try it in a minute

You don't need a scan of your own: every download includes three small made-up ones, two of them faulty on purpose. [Install dicomlie](#install), then run this in a terminal:

```sh
dicomlie /usr/local/share/dicomlie/demo   # macOS
./dicomlie demo                           # Linux, in the extracted folder
.\dicomlie.exe demo                       # Windows, in the extracted folder
```

## Install

Download the file for your system from [Releases](../../releases/latest):

| System | File |
|---|---|
| macOS 15 or newer, Apple silicon or Intel | `dicomlie-VERSION-macos.pkg` |
| Windows 10 or 11, x86-64 (experimental) | `dicomlie-VERSION-windows-x86_64.zip` |
| Linux x86-64 | `dicomlie-VERSION-linux-x86_64.tar.gz` |
| Linux arm64 | `dicomlie-VERSION-linux-arm64.tar.gz` |

The Linux programs are built on Ubuntu 24.04 and may not run on older distributions. The downloads aren't code-signed, so macOS and Windows may warn you. The [PDF manual](manual/dicomlie-manual.pdf) has the steps for each system.

## Use

Give it a file or a folder. Folders are searched all the way down.

```sh
dicomlie path/to/scans          # check files or folders
dicomlie --json path/to/scans   # the same results as JSON
dicomlie --tags path/to/scans   # print the technical tags it read
```

The exit code is 0 if nothing was flagged, 1 if something was, and 2 if it could not run.

It works offline, never changes your files, and doesn't store or print patient names. Error messages do include file paths.

## How well does it work?

We took real public scans that had passed, broke copies of them on purpose, and counted how often dicomlie noticed. It caught **all 497 faults that slice positions and image size can reveal**. It can't notice a missing first or last slice, because the slices that remain still look evenly spaced.

| Planted fault | Caught |
|---|---|
| One slice missing from inside the stack | 108 of 108 |
| Header spacing 20% too small | 108 of 108 |
| One slice duplicated | 108 of 108 |
| One slice moved by 20% of the gap | 108 of 108 |
| Pixel size 10% too large | 65 of 65 |
| **Last slice missing** | **0 of 108:** slice positions can't reveal this |
| No fault (control) | 108 of 108 correctly passed |

**The scans:** 305 public CT and MR series (10,311 files) from the [NCI Imaging Data Commons](https://portal.imaging.datacommons.cancer.gov/). The faults were planted only in scans set aside while the rules were chosen.

**Reading the labels:** dicomlie read the same values as [pydicom](https://pydicom.github.io), a widely used DICOM library: 153,930 values from 10,262 files, with no differences. It refused the other 49 files, which use the unsupported big-endian format.

**Agreement:** a separate Python implementation of the same rules gave the same verdict 912 times out of 915. The other 3 are for the one series it refused.

This shows that dicomlie applies its rules correctly and catches simple, clean faults. It doesn't give a real-world false-alarm rate, because nobody has labelled which public scans are truly faulty, and it isn't clinical validation. See the [full results](bench/RESULTS.md), and the [method, limits and how to rerun it](bench/README.md).

## Use with AI agents

You can also ask an AI assistant in plain words to check a folder of scans, and it will run dicomlie for you.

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

## Words used here

| Word | Meaning |
|---|---|
| CT, MR (MRI) | Two kinds of scanner that image the inside of the body, slice by slice |
| DICOM | The standard file format for medical images. dicomlie is named after headers that "lie" |
| Header | The hidden label in each file: sizes, positions and scanner settings |
| Series | One stack of slices made together |
| Slice spacing | The distance between the centres of neighbouring slices |
| Field of view | The width of the area shown in the image |
