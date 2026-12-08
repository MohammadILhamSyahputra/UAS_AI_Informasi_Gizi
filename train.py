from ultralytics import YOLO


def main():
    model = YOLO("yolo11n.pt")

    model.train(
        data="tabel_informasi_nilai_gizi.v2i.yolov11/data.yaml",
        epochs=50,
        imgsz=512,
        batch=4,
    )

    metrics = model.val(
        data="tabel_informasi_nilai_gizi.v2i.yolov11/data.yaml"
    )

    print("Precision:", metrics.box.mp)
    print("Recall   :", metrics.box.mr)
    print("mAP50    :", metrics.box.map50)
    print("mAP50-95 :", metrics.box.map)


if __name__ == "__main__":
    main()