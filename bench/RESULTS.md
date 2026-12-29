# Benchmark results: dicomlie 0.3.1

Written by `bench/bench.py`. See [README.md](README.md) for what this does and doesn't show.

## Agreement with a separate implementation

| Set | Series | Files | Manufacturer names | Collections | Verdicts | Agree | Refused | Differ |
|---|---|---|---|---|---|---|---|---|
| development | 146 | 2,159 | 25 | 43 | 438 | 438 | 0 | 0 |
| held-out | 159 | 8,152 | 32 | 54 | 477 | 474 | 3 | 0 |

Refused means dicomlie said it can't read the file, for example because it is big-endian.

## Values read, compared with pydicom

| Files compared | Files refused | Values compared | Of which present in the file | Different |
|---|---|---|---|---|
| 10,262 | 49 | 153,930 | 114,906 | 0 |

## Planted faults, held-out scans

| Fault | Scans | Correct result |
|---|---|---|
| None (control: file rewritten, values unchanged) | 108 | 108 (100.0%) |
| One slice missing from inside the stack | 108 | 108 (100.0%) |
| Header spacing 20% too small | 108 | 108 (100.0%) |
| One slice duplicated | 108 | 108 (100.0%) |
| One slice moved by 20% of the gap | 108 | 108 (100.0%) |
| Pixel size 10% too large | 65 | 65 (100.0%) |
| Last slice missing | 108 | 0 (0.0%) |

## What dicomlie said about the unmodified held-out scans

| Check | Level | Reason | CT | MR |
|---|---|---|---|---|
| slice_spacing | fail | header disagrees | 0 | 7 |
| slice_spacing | fail | some positions duplicated | 2 | 0 |
| slice_spacing | fail | uneven gaps | 18 | 1 |
| slice_spacing | pass | even | 46 | 62 |
| slice_spacing | refused | several directions | 1 | 0 |
| slice_spacing | warn | no positions | 3 | 0 |
| slice_spacing | warn | one position | 0 | 1 |
| slice_spacing | warn | repeats at every position | 0 | 7 |
| slice_spacing | warn | several directions | 6 | 5 |
| field_of_view | pass | match | 56 | 33 |
| field_of_view | refused | match | 1 | 0 |
| field_of_view | skip | no tags | 14 | 46 |
| field_of_view | warn | mismatch | 5 | 4 |
| exposure | info | mismatch | 18 | 0 |
| exposure | pass | match | 35 | 0 |
| exposure | refused | no tags | 1 | 0 |
| exposure | skip | no tags | 22 | 83 |
