from collections import Counter
from ultralytics import YOLO


def main():
    model = YOLO("runs/detect/train-2/weights/best.pt")

    results = model.predict(
        source="abon.jpg",  # Ganti sesuai nama file foto uji
        conf=0.25,
        save=True,
    )

    counter = Counter()
    for result in results:
        for box in result.boxes:
            class_id = int(box.cls[0])
            confidence = float(box.conf[0])
            name = model.names[class_id]
            counter[name] += 1
            print("Class :", name, "| Confidence :", round(confidence, 4))

    print("\n==============================")
    print("JUMLAH OBJEK")
    print("==============================")
    for name, jumlah in counter.items():
        print(name, ":", jumlah)

    results[0].show()


if __name__ == "__main__":
    main()