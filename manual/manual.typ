#let ink = rgb("#16232e")
#let accent = rgb("#0b6e75")
#let soft = rgb("#eef4f4")
#let red = rgb("#b3372b")
#let muted = rgb("#5b6872")

#set document(title: "dicomlie User Manual", author: "dicomlie")
#set text(font: ("Avenir Next", "Helvetica Neue"), size: 10.5pt, fill: ink)
#set par(leading: 0.72em, spacing: 1.1em)
#show raw: set text(font: "Menlo", size: 8.6pt)
#show raw.where(block: true): it => block(fill: soft, inset: 10pt, radius: 3pt, width: 100%, breakable: false, it)
#show link: set text(fill: accent)
#set heading(numbering: "1.1")
#show heading.where(level: 1): it => { if it.body not in ([Privacy], [Glossary], [Licences]) { pagebreak(weak: true) }; block(above: 2.2em, below: 1.1em, text(size: 21pt, weight: "bold", it)) }
#show heading.where(level: 2): it => block(above: 1.6em, below: 0.8em, text(size: 13pt, weight: "bold", fill: accent, it))
#set table(stroke: (x, y) => (bottom: 0.5pt + rgb("#c9d3d6")), inset: (x: 7pt, y: 7pt), align: left + top)
#show table.cell.where(y: 0): set text(weight: "bold")
#show table: set par(justify: false)
#show figure.caption: set text(size: 9pt, fill: muted)
#let note(title, body, color: accent) = block(width: 100%, inset: 11pt, radius: 3pt, fill: color.lighten(91%), breakable: false)[#text(weight: "bold", fill: color)[#title] \ #body]

#page(margin: 2.6cm, fill: ink)[
  #set text(fill: white)
  #v(5.2cm)
  #text(size: 46pt, weight: "bold")[dicomlie]
  #v(-0.6cm)
  #text(size: 17pt)[Checks whether DICOM scan headers\ agree with themselves]
  #v(1.2cm)
  #for i in range(9) { place(dx: i * 1.15cm + if i > 5 { 1.15cm } else { 0cm }, rect(width: 0.28cm, height: 4.4cm, fill: rgb("#6fc3c5"))) }
  #place(dx: 6 * 1.15cm, rect(width: 0.28cm, height: 4.4cm, stroke: (paint: rgb("#ff9a86"), dash: "dashed")))
  #v(1fr)
  #text(size: 12pt)[User Manual \ Version 0.3.1, December 2026]
  #v(0.3cm)
  #text(size: 9.5pt)[For research and data quality checks only. Not a medical device.]
]

#set page(margin: (x: 2.5cm, y: 2.4cm), numbering: "1", footer: context [#set text(size: 8.5pt, fill: muted); dicomlie 0.3.1 User Manual #h(1fr) #counter(page).display()])
#counter(page).update(1)
#text(size: 21pt, weight: "bold")[Contents]
#v(0.4cm)
#outline(title: none, depth: 2, indent: 1.2em)

= Introduction

dicomlie is a command-line program that reads the headers of CT and MR scans and checks whether they are consistent. You give it a folder. It tells you which series look sound, which contradict themselves, and what the contradiction could do to a measurement.

== The problem

A DICOM file holds an image plus a header describing it: how far apart the slices are, how wide the image is, how the scanner was set. Software uses those values to turn pixels into millimetres. When a value is wrong, the image can still look normal while every volume measured from it is wrong.

This happens in practice. In #link("https://www.ncbi.nlm.nih.gov/pmc/articles/PMC12548635/")[one published study], 182 of 985 CT scans of baboon skulls (18.5%) triggered an "inconsistent slice spacing" error when loaded into 3D Slicer. The software's automatic correction then disagreed with the spacing listed by the repository.

== What dicomlie does

A header viewer prints what the header claims. dicomlie tests those claims against independent evidence:

#table(columns: (3.4cm, 1fr, 1fr),
  [Claim], [Compared with], [Finds],
  [Slice spacing], [The 3D position of every slice], [Wrong spacing, missing slices, duplicates],
  [Image width], [Pixel size × number of columns], [Cropped or resampled images],
  [X-ray exposure], [Tube current × exposure time], [Exposure values that don't add up (information only)],
)

== Who it is for

- *Researchers and AI teams* checking a dataset before measuring or training on it.
- *Data engineers* adding a quality gate to an imaging pipeline.
- *AI agents*, such as Claude, checking scans on your behalf.
- *Students* learning how scan geometry is stored.

#note("Not for clinical use", color: red)[dicomlie has not been clinically validated and is not a medical device. Do not use it to diagnose, plan treatment or decide whether a clinical scan is acceptable. A PASS means only that the checks described here found no contradiction.]

= Installation

#table(columns: (3.2cm, 1fr, 1fr),
  [System], [You need], [Download],
  [macOS], [macOS 15 or newer, on Apple silicon or Intel], [`dicomlie-0.3.1-macos.pkg`],
  [Windows], [64-bit Windows 10 or 11 on an x86-64 PC. Experimental], [`dicomlie-0.3.1-windows-x86_64.zip`],
  [Linux], [Ubuntu 24.04, or a distribution at least as new, on x86-64 or arm64], [`dicomlie-0.3.1-linux-x86_64.tar.gz` or `...-linux-arm64.tar.gz`],
)

No other software is needed. Get the file from the project's Releases page.

#note("Check the download first")[These files aren't code-signed, so macOS or Windows may warn you. Compare the file's SHA-256 checksum with its line in `SHA256SUMS.txt` on the Releases page. If they differ, don't install it.

- macOS: `shasum -a 256 FILE`
- Linux: `sha256sum FILE`
- Windows PowerShell: `Get-FileHash FILE`]

== macOS

+ Double-click the `.pkg` file and follow the steps. You need an administrator password.
+ If macOS blocks it, open *System Settings > Privacy & Security* and choose *Open Anyway*.
+ Open Terminal and run `dicomlie --version`. You should see `dicomlie 0.3.1`.

The program goes in `/usr/local/bin`. The manual, demo scans and licences go in `/usr/local/share/dicomlie`. To uninstall:

```
sudo rm /usr/local/bin/dicomlie
sudo rm -r /usr/local/share/dicomlie
sudo pkgutil --forget local.dicomlie.cli
```

== Windows

+ Right-click the `.zip` file and choose *Extract All*.
+ Open the extracted folder until you see `dicomlie.exe`.
+ Right-click an empty area, choose *Open in Terminal*, and run:

```
.\dicomlie.exe --version
```

If SmartScreen appears and the checksum matched, choose *More info*, then *Run anyway*. To uninstall, delete the folder.

== Linux

```
tar -xzf dicomlie-0.3.1-linux-x86_64.tar.gz
cd dicomlie-0.3.1-linux-x86_64
./dicomlie --version
```

To run it from any folder, copy it onto your path with `sudo install dicomlie /usr/local/bin/`. To uninstall, delete the folder and that copy.

= Quick start

Every download includes three synthetic series. They hold no patient data and no images, only headers. On macOS, check all three with:

```
dicomlie /usr/local/share/dicomlie/demo
```

On Linux, run `./dicomlie demo` in the extracted folder. On Windows, run `.\dicomlie.exe demo`.

#raw(block: true, read("demo-output.txt").trim())

- *Series 1* is consistent.
- *Series 2* claims slices 1 mm apart, but their positions are 1.25 mm apart. Volumes calculated from the header would be 20% too small.
- *Series 3* has a gap twice as large as the others. A slice has been left out.

Now try your own data. Folders are searched all the way down, and files are grouped by series automatically:

```
dicomlie ~/Scans/study-01
```

dicomlie never changes your files.

= Commands

#table(columns: (6cm, 1fr),
  [Command], [What it does],
  [`dicomlie PATH...`], [Checks one or more files or folders],
  [`dicomlie --json PATH...`], [Checks, and prints JSON, including the paths of unreadable files],
  [`dicomlie --mcp`], [Serves AI agents. See the next chapter],
  [`dicomlie --tags PATH...`], [Prints the technical values read from each slice, one per line, separated by a tab],
  [`dicomlie --help`], [Shows the help text],
  [`dicomlie --version`], [Shows the version],
)

Put quotes around paths that contain spaces: `dicomlie "My Scans"`.

== Result levels

#table(columns: (2cm, 1fr, 1fr),
  [Level], [Meaning], [What to do],
  [PASS], [The values agree], [Nothing],
  [WARN], [The values disagree, but there may be a valid reason], [Look at the series before using it],
  [FAIL], [The slice positions show a real contradiction or gap], [Don't measure from it until you know why],
  [INFO], [Worth knowing, but not evidence of an error], [Nothing, unless you use those values],
  [SKIP], [The check doesn't apply, or its tags are absent], [Nothing. The check did not run, so it is not a pass],
)

Two other lines can appear. `UNREADABLE` names a DICOM file that could not be read and why. `Skipped N files` counts files that aren't DICOM.

== Use it in a script

The exit code lets a pipeline stop on suspicious data:

#table(columns: (2cm, 1fr),
  [Code], [Meaning],
  [0], [Nothing was flagged, or no DICOM files were found],
  [1], [At least one WARN, FAIL or unreadable file],
  [2], [dicomlie could not run, for example because a path doesn't exist],
)

```
dicomlie incoming/ || echo "check this scan before using it"
```

= Use with AI agents

An AI assistant can call dicomlie as a tool: you ask a question in plain words, and it runs the checks and explains the result. This uses the Model Context Protocol (MCP), an open standard for connecting assistants to tools. The assistant must run on, or be connected to, the computer that holds the scans.

== Connect Claude Code

```
claude mcp add --scope user dicomlie -- dicomlie --mcp
```

If `dicomlie` isn't on your path, use its full path after `--`.

== Connect Claude Desktop

Open *Settings > Developer > Edit Config*, add this, then restart the app:

```
{
  "mcpServers": {
    "dicomlie": {
      "command": "/usr/local/bin/dicomlie",
      "args": ["--mcp"]
    }
  }
}
```

On Windows, use the full path to `dicomlie.exe` with doubled backslashes, such as `"C:\\Tools\\dicomlie.exe"`. If the file already lists other servers, add only the `dicomlie` entry. Other MCP assistants need the same two things: the program's path and the argument `--mcp`.

== Ask a question

#block(fill: soft, inset: 10pt, radius: 3pt, width: 100%)[Check the scans in /usr/local/share/dicomlie/demo and tell me which ones I shouldn't measure volumes from.]

The assistant calls the `check_dicom` tool with a list of full paths. It gets back the same results you would see, grouped by series. Results don't name the folder, so ask it to check one subfolder at a time if you need to know which scan was flagged.

== Privacy and safety

- *Read-only:* the tool can't change, copy or upload files. It can check any file your account can read.
- *What the assistant receives:* results leave out file names, series IDs and patient details, because the assistant may send them to its AI provider.
- *What you type is sent too:* avoid folder paths that contain a patient's name.
- *Untrusted text:* a header could hold text meant to mislead an AI. dicomlie shortens the text it returns and strips unusual characters, but this can't remove every risk.
- *Check important answers:* an assistant can misread a result. Run dicomlie yourself before relying on it.

= The checks in detail

== Slice spacing

Each slice stores the 3D position of its first pixel. dicomlie measures how far apart the slices are along the direction they are stacked, sorts them, and compares the gaps.

#figure(caption: [Even gaps pass. A missing slice leaves one gap larger than the rest.])[
  #let row(xs, label, bad: none) = stack(dir: ltr, spacing: 0.5cm, box(width: 2.6cm, height: 1.5cm, align(right + horizon, label)), box(width: 9.5cm, height: 1.5cm)[
    #for x in xs { place(dx: x * 1.3cm, rect(width: 0.2cm, height: 1.5cm, fill: accent)) }
    #if bad != none { place(dx: bad * 1.3cm, rect(width: 0.2cm, height: 1.5cm, stroke: (paint: red, dash: "dashed"))) }
  ])
  #v(0.2cm)
  #row((0, 1, 2, 3, 4, 5, 6), [Even])
  #v(0.3cm)
  #row((0, 1, 2, 3, 5, 6), [Slice missing], bad: 4)
  #v(0.2cm)
]

#table(columns: (4.4cm, 1fr),
  [Result], [Reason],
  [PASS], [All gaps match within 0.5% (or 0.01 mm, if larger), and match the header if it states a spacing],
  [FAIL, header is wrong], [Gaps are even but differ from `SpacingBetweenSlices`],
  [FAIL, uneven gaps], [Slices may be missing, or the series may cover separate regions],
  [FAIL, shared position], [Only some positions hold more than one slice, so there may be duplicates],
  [WARN, repeats], [Every position holds the same number of images, as in multi-phase or contrast-timing scans. Separate them before measuring],
  [WARN, no single stack], [Positions are missing, or slices point in different directions],
  [SKIP], [Scout images, which aren't a stack of slices],
)

Because spacing is measured along the stacking direction, tilted and sagittal scans are handled correctly.

*Why it matters:* volume is proportional to spacing. If the header says 1.00 mm and the truth is 1.25 mm, the calculated volume is 1.00 / 1.25 = 80% of the real one, or 20% too small.

== Field of view

`ReconstructionDiameter` is the width of the circle the scanner reconstructed. It should match the pixel size multiplied by the number of columns. A difference over 2% gives a WARN.

A WARN is often harmless: someone may have cropped or resampled the image. It still tells you that the file is not the scanner's original output.

== Exposure

This check is for CT only. Tube current (mA) × time (s) should give the stated exposure (mAs), within 10% or 1 mAs. Some scanners divide by the spiral pitch, and dicomlie accepts that too.

Manufacturers fill these tags so differently that a mismatch is common in correct scans. It is therefore shown as INFO and never flagged. Do not use these values to estimate patient dose.

= A real example

These two GE CT series come from the public #link("https://portal.imaging.datacommons.cancer.gov/")[NCI Imaging Data Commons]:

#raw(block: true, read("public-output.txt").trim())

*Series 1* has gaps from 2 mm to 106 mm. The images may cover separate regions on purpose, or slices may be missing. Either way, software that assumes an even stack would give a wrong volume.

*Series 2* has even slices, but its header omits the spacing, so there is no claim to compare. Its exposure values don't match. That is common and the header alone can't show why, so it is shown as INFO and not flagged.

= Privacy

- dicomlie works offline and makes no network connections.
- It doesn't store or print patient names, IDs or birth dates.
- It never modifies, copies or uploads your files.

#note("Take care when sharing output", color: red)[Error messages include file paths, which can contain patient names or IDs. `--tags` prints the series UID, which can link back to a patient record. dicomlie does not anonymize files or check whether they are anonymized.]

= Benchmark

dicomlie was tested on 305 public CT and MR series (10,311 files) from the NCI Imaging Data Commons. Of these, 159 were held out while the rules were chosen.

== Planted faults

One known fault was added to a copy of each held-out scan that had passed:

#table(columns: (1fr, 5.4cm),
  [Planted fault], [Caught],
  [One slice missing from inside the stack], [108 of 108],
  [Header spacing 20% too small], [108 of 108],
  [One slice duplicated], [108 of 108],
  [One slice moved by 20% of the gap], [108 of 108],
  [Pixel size 10% too large], [65 of 65],
  [*Last slice missing*], [*0 of 108*],
  [No fault (control)], [108 of 108 correctly passed],
)

A slice missing from either end leaves the remaining gaps even, so slice positions can't reveal it. If you know how many slices to expect, check the count yourself.

== Agreement with a second implementation

A separate Python program applied the same rules to all 305 series. The two gave the same verdict 912 times out of 915. dicomlie refused the other 3, all from one series in the unsupported big-endian format.

== What this does and doesn't show

- *It shows* that dicomlie applies its rules correctly and catches simple, clean faults across many manufacturers.
- *It doesn't give a real-world false-alarm rate.* Nobody has labelled which public scans are truly faulty. A FAIL can also be deliberate, such as an export of selected slices.
- *One correction came from the held-out scans:* a header spacing of -4.0 mm caused a false alarm. That was fixed before these results.
- *It isn't clinical validation.*

The scan list, script and full results are in the `bench` folder of the #link("https://github.com/KarthikDani/Dicomlie")[project repository], so anyone can repeat the test.

= Limitations

- *File types:* it reads explicit and implicit little-endian DICOM, including files with compressed images. It reports big-endian and deflated files as unreadable.
- *Enhanced multi-frame files:* geometry stored per frame is not read, so spacing can't be checked.
- *Missing end slices* can't be detected. See the previous chapter.
- *Files without the standard `DICM` marker* are counted as not DICOM.
- *Pixels are not examined.* It can't detect a poor image or wrong Hounsfield units.
- *Size:* files over 256 MB are refused, and the run stops.
- *Windows support is experimental* in Blood, the language dicomlie is written in.
- *Blood is new:* Blood is a pre-alpha language whose memory-safety checker has known gaps. Don't expose dicomlie to untrusted uploads without isolating it.

== How it was tested

#table(columns: (4.4cm, 1fr),
  [Test], [Result],
  [Automated tests], [30 tests, run on macOS, Windows and Linux before each release],
  [Comparison with pydicom], [153,930 values from 10,262 public files, with no differences],
  [Corrupted input], [124,310 randomly damaged files, with no crashes],
)

The comparison used the public scans from the Benchmark chapter, except 49 big-endian files that dicomlie refuses. These results show that the values are read correctly. They do not prove that every faulty scan will be found.

== Licences

dicomlie is © 2026 Karthik Dani, under the MIT licence. It includes code from the Blood standard library, © 2026 Anomaly, also under the MIT licence. Its licence and third-party notices are in the `licences` folder beside this manual.

= Troubleshooting

#table(columns: (5.4cm, 1fr),
  [What you see], [What to do],
  [`command not found`], [On macOS, open a new Terminal window. On Windows and Linux, run it from its folder with `.\dicomlie.exe` or `./dicomlie`],
  [`No DICOM files found`], [Check the path. The files may lack the `DICM` marker],
  [`No such file or directory`], [Check the spelling, and put quotes around paths with spaces],
  [`UnsupportedSyntax`], [The file is big-endian, deflated or doesn't state its encoding. Convert it to explicit little-endian first],
  [`Truncated`], [The file is incomplete or damaged. Copy or download it again],
  [Every check says SKIP], [The header lacks the needed tags. Use `--tags` to see what was read],
  [One scan fails as uneven], [Check whether it covers several regions or phases before assuming data is lost],
)

= Glossary

#table(columns: (4.2cm, 1fr),
  [Term], [Meaning],
  [DICOM], [The standard file format for medical images],
  [Header], [The part of a DICOM file that describes the image and how it was made],
  [Tag], [One header field, identified by a pair of numbers such as (0018,0088)],
  [Series], [A set of images made together, usually one stack of slices],
  [Slice thickness], [How much tissue one image covers. Not the same as spacing],
  [Slice spacing], [The distance between the centres of neighbouring slices],
  [Field of view], [The width of the area shown in the image],
  [mA and mAs], [X-ray tube current, and current multiplied by time in seconds],
  [Pitch], [How far the table moves per rotation, relative to the beam width],
  [Transfer syntax], [How the file's data is encoded],
)
