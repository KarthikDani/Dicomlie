# Benchmark

Tests dicomlie's verdicts on public CT and MR scans. The latest numbers are in [RESULTS.md](RESULTS.md).

```sh
pip install numpy pydicom
python bench/bench.py --program ./dicomlie --write bench/RESULTS.md
```

It downloads only the headers, never the images, into `bench/data` (ignored by Git). The first run takes several minutes; later ones reuse the files. The exit code is 1 if any value or verdict differs or a detectable planted fault is missed.

## What it measures

1. **Values.** Every value dicomlie reads from each file must equal what pydicom reads.
1. **Agreement.** `bench.py` contains a second implementation of the rules, in Python with pydicom and NumPy. It shares no code with dicomlie, and both must give the same verdict on every scan.
1. **Planted faults.** It takes held-out scans that pass, plants one known fault in a copy, and counts how often dicomlie gives the right result. One control has no fault. One fault, a missing last slice, can't be detected from spacing, and is included to show that limit.
1. **Unmodified scans.** It lists what dicomlie said about each held-out scan and why.

## The scans

`series.json` lists every series, from the [NCI Imaging Data Commons](https://portal.imaging.datacommons.cancer.gov/), with its collection, DOI and licence (CC BY 3.0 or 4.0). No scan data is stored in this repository.

- **Development:** scans looked at while choosing the rules for version 0.3.0.
- **Held-out:** drawn at random, spread across manufacturers and collections, after excluding the development scans, and not used to choose those rules, with one exception: a held-out scan with a header spacing of -4.0 mm showed that the sign should be ignored, and that was fixed before these results. The two sets can share collections.

## What it doesn't show

- **Agreement isn't truth.** The same author wrote both implementations from the same rules, so a mistaken rule would be wrong in both.
- **Nobody has labelled these scans.** When an unmodified scan is flagged, the benchmark can't say whether it is truly faulty, so there is no real-world false-alarm rate. Before release, the slice gaps behind every spacing FAIL in the held-out set were reviewed: each remaining one has a gap, a duplicate or a header that contradicts the positions. Some may be deliberate, such as exports of selected slices.
- **Planted faults are simple and clean.** Real errors can be messier.
- **It isn't a random sample of hospital scans.** The spread across manufacturers is deliberate, and the collections are mostly cancer research.
- **It isn't clinical validation.** dicomlie is not a medical device.
