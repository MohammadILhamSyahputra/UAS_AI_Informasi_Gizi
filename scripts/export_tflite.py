"""Export trained YOLO11n model (best.pt) to TFLite for Android and verify output tensors.

Uses PyTorch -> ONNX (Ultralytics) -> SavedModel + TFLite (onnx2tf) so it works
natively on Windows without requiring Linux/macOS LiteRT tooling.
"""

from __future__ import annotations

import shutil
import tempfile
from pathlib import Path

import numpy as np
import onnx2tf
from PIL import Image, ImageOps
from ultralytics import YOLO

ROOT = Path(__file__).resolve().parent.parent
PT_MODEL = ROOT / "runs" / "detect" / "train-2" / "weights" / "best.pt"
DEST_DIR = ROOT / "mobile" / "assets" / "models"
DEST_TFLITE = DEST_DIR / "best_float32.tflite"
IMGSZ = 512
CONF_THRESHOLD = 0.25


def letterbox_rgb(img: Image.Image, target: int = IMGSZ) -> tuple[np.ndarray, float, int, int]:
    """Resize preserving aspect ratio with 114-gray padding (matching Ultralytics)."""
    orig_w, orig_h = img.size
    scale = min(target / orig_w, target / orig_h)
    new_w = round(orig_w * scale)
    new_h = round(orig_h * scale)
    resized = img.resize((new_w, new_h), Image.Resampling.BILINEAR)

    pad_x = (target - new_w) // 2
    pad_y = (target - new_h) // 2
    canvas = Image.new("RGB", (target, target), (114, 114, 114))
    canvas.paste(resized, (pad_x, pad_y))
    arr = np.asarray(canvas, dtype=np.float32) / 255.0
    return np.expand_dims(arr, axis=0), scale, pad_x, pad_y


def verify_tflite(tflite_path: Path) -> None:
    try:
        from ai_edge_litert.interpreter import Interpreter  # type: ignore
    except ImportError:
        import tensorflow as tf  # type: ignore

        Interpreter = tf.lite.Interpreter

    interp = Interpreter(model_path=str(tflite_path))
    interp.allocate_tensors()

    in_det = interp.get_input_details()[0]
    out_det = interp.get_output_details()[0]
    print(f"TFLite input : shape={in_det['shape'].tolist()} dtype={in_det['dtype']}")
    print(f"TFLite output: shape={out_det['shape'].tolist()} dtype={out_det['dtype']}")

    samples = [ROOT / "susu.jpeg", ROOT / "kopi.jpeg", ROOT / "abon.jpg"]
    for sample in samples:
        if not sample.exists():
            continue
        img = ImageOps.exif_transpose(Image.open(sample)).convert("RGB")
        inp, scale, pad_x, pad_y = letterbox_rgb(img, IMGSZ)

        # Match NHWC vs NCHW automatically if needed
        if tuple(in_det["shape"]) == (1, 3, IMGSZ, IMGSZ):
            inp_tensor = np.transpose(inp, (0, 3, 1, 2))
        else:
            inp_tensor = inp

        interp.set_tensor(in_det["index"], inp_tensor)
        interp.invoke()
        out = interp.get_tensor(out_det["index"])[0]  # Expected shape: (5, N) or (N, 5)

        if out.shape[0] == 5:
            out = out.T  # -> (N, 5): [cx, cy, w, h, conf]

        confs = out[:, 4]
        best_idx = int(np.argmax(confs))
        cx, cy, w, h, conf = [float(v) for v in out[best_idx]]

        normalized = max(abs(cx), abs(cy), abs(w), abs(h)) <= 2.0
        mul = float(IMGSZ) if normalized else 1.0
        x1 = ((cx - w / 2.0) * mul - pad_x) / scale
        y1 = ((cy - h / 2.0) * mul - pad_y) / scale
        x2 = ((cx + w / 2.0) * mul - pad_x) / scale
        y2 = ((cy + h / 2.0) * mul - pad_y) / scale

        print(
            f"{sample.name:10s} | conf={conf:.4f} | normalized={normalized} | "
            f"raw=({cx:.3f},{cy:.3f},{w:.3f},{h:.3f}) | "
            f"xyxy=({x1:.1f},{y1:.1f},{x2:.1f},{y2:.1f}) in {img.size}"
        )


def main() -> None:
    if not PT_MODEL.exists():
        raise FileNotFoundError(f"Model not found: {PT_MODEL}")

    with tempfile.TemporaryDirectory(prefix="yolo_tflite_export_") as tmpdir:
        tmp = Path(tmpdir)
        pt_copy = tmp / "best.pt"
        shutil.copy2(PT_MODEL, pt_copy)

        print(f"Step 1/2: Exporting {PT_MODEL} -> ONNX (imgsz={IMGSZ})...")
        model = YOLO(str(pt_copy))
        onnx_path = Path(str(model.export(format="onnx", imgsz=IMGSZ, simplify=True)))
        print(f"ONNX exported: {onnx_path}")

        tf_out_dir = tmp / "saved_model"
        print("Step 2/2: Converting ONNX -> TFLite via onnx2tf...")
        # Bypass onnx2tf's remote GitHub test-data download with local sample tensor
        import onnx2tf.onnx2tf as onnx2tf_mod

        rng = np.random.default_rng(42)
        local_test_data = rng.random((4, IMGSZ, IMGSZ, 3), dtype=np.float32)
        onnx2tf_mod.download_test_image_data = lambda: local_test_data

        onnx2tf.convert(
            input_onnx_file_path=str(onnx_path),
            output_folder_path=str(tf_out_dir),
            copy_onnx_input_output_names_to_tflite=True,
            output_signaturedefs=True,
            non_verbose=True,
        )

        candidates = sorted(tf_out_dir.glob("*float32*.tflite")) or sorted(
            tf_out_dir.glob("*.tflite")
        )
        if not candidates:
            raise FileNotFoundError(f"No .tflite file found in {tf_out_dir}")
        tflite_src = candidates[0]

        DEST_DIR.mkdir(parents=True, exist_ok=True)
        shutil.copy2(tflite_src, DEST_TFLITE)
        size_mb = DEST_TFLITE.stat().st_size / (1024 * 1024)
        print(f"Copied TFLite model to {DEST_TFLITE} ({size_mb:.2f} MB)")

    verify_tflite(DEST_TFLITE)


if __name__ == "__main__":
    main()
