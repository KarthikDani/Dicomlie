"""Writes three small synthetic CT series (headers only, no patient, no pixels).

Run: uv run --with pydicom scripts/make_demo.py
"""
from pathlib import Path
from pydicom.dataset import Dataset, FileMetaDataset
from pydicom.uid import ExplicitVRLittleEndian

CT_IMAGE = "1.2.840.10008.5.1.4.1.1.2"
ROOT = "2.25.7300100"
OUT = Path(__file__).resolve().parent.parent / "installer" / "demo"
SERIES = {
    "1-good": [0, 1, 2, 3, 4],
    "2-wrong-spacing": [0, 1.25, 2.5, 3.75, 5],
    "3-missing-slice": [0, 1, 2, 4, 5],
}

for number, (name, positions) in enumerate(SERIES.items(), 1):
    (OUT / name).mkdir(parents=True, exist_ok=True)
    for i, z in enumerate(positions, 1):
        d = Dataset()
        d.file_meta = FileMetaDataset()
        d.file_meta.TransferSyntaxUID = ExplicitVRLittleEndian
        d.file_meta.MediaStorageSOPClassUID = d.SOPClassUID = CT_IMAGE
        d.file_meta.MediaStorageSOPInstanceUID = d.SOPInstanceUID = f"{ROOT}{number}.{i}"
        d.StudyInstanceUID, d.SeriesInstanceUID = f"{ROOT}0", f"{ROOT}{number}"
        d.Modality, d.Manufacturer = "CT", "Synthetic demo"
        d.PatientName, d.PatientID = "DEMO^SYNTHETIC", "DEMO"
        d.InstanceNumber, d.Rows, d.Columns = i, 512, 512
        d.SliceThickness, d.SpacingBetweenSlices = "1.0", "1.0"
        d.PixelSpacing, d.ReconstructionDiameter = ["0.68359375"] * 2, "350"
        d.ExposureTime, d.XRayTubeCurrent, d.Exposure = 500, 200, 100
        d.ImagePositionPatient = ["-175", "-175", str(z)]
        d.ImageOrientationPatient = ["1", "0", "0", "0", "1", "0"]
        d.save_as(OUT / name / f"slice{i}.dcm", enforce_file_format=True)
