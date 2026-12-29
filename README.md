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
dicomlie --tags path/to/scans   # print the technical tags it read
```

The exit code is 0 if nothing was flagged, 1 if something was, and 2 if it could not run.

It works offline, never changes your files, and doesn't store or print patient names. Error messages do include file paths.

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
| `scripts/` | Packaging, and the generator for the synthetic demo scans |
| `manual/` | Manual source; rebuild with `typst compile manual/manual.typ manual/dicomlie-manual.pdf` |

To release, change `VERSION` in `main.blood` and push to `main`. GitHub Actions builds and tests every system, then publishes only if all of them pass.

## License

[MIT](LICENSE). The downloads also contain code from the Blood standard library; see [`installer/licences/`](installer/licences/).
