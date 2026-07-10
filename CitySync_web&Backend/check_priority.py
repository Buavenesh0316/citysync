import numpy as np
import pickle
import io
from PIL import Image
from tensorflow.keras.models import load_model

# Load model
print("Loading model...")
model = load_model("ai/priority_model.keras")
classes = pickle.load(open("ai/priority_classes.pkl", "rb"))
print(f"Classes: {classes}")

def predict(img_path):
    img = Image.open(img_path).convert('RGB').resize((128, 128))
    arr = np.array(img) / 255.0
    arr = np.expand_dims(arr, axis=0)
    pred = model.predict(arr, verbose=0)
    predicted = classes[np.argmax(pred)]
    print(f"\nImage  : {img_path}")
    print(f"High   : {pred[0][0]*100:.1f}%")
    print(f"Low    : {pred[0][1]*100:.1f}%")
    print(f"Medium : {pred[0][2]*100:.1f}%")
    print(f"Result : {predicted}")
    return predicted

# Test all 3 categories
import os
for cat in ['High', 'Medium', 'Low']:
    folder = f"ai/dataset/{cat}"
    imgs = [f for f in os.listdir(folder) if f.endswith(('.jpg','.jpeg','.png'))]
    if imgs:
        predict(f"{folder}/{imgs[0]}")

# Test your own image
print("\n" + "="*40)
path = input("Enter your own image path (or Enter to skip): ").strip()
if path:
    predict(path)