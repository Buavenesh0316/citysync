"""
=====================================================
 CitySync — Image Priority Prediction Model
 Model: CNN from scratch + Data Augmentation
 Classes: High / Medium / Low
 Place this file in: D:\CitySync\ai\
=====================================================
"""

import os
import numpy as np
import matplotlib.pyplot as plt
from tensorflow.keras.models import Sequential
from tensorflow.keras.layers import (
    Conv2D, MaxPooling2D, Flatten,
    Dense, Dropout, BatchNormalization
)
from tensorflow.keras.preprocessing.image import ImageDataGenerator
from tensorflow.keras.callbacks import EarlyStopping, ModelCheckpoint
import pickle

# ── Config ────────────────────────────────────────────────────────────
DATASET_DIR = "dataset"       # folder with High/Medium/Low subfolders
IMG_SIZE    = (128, 128)      # resize all images to 128x128
BATCH_SIZE  = 16              # small batch for small dataset
EPOCHS      = 50              # max epochs (early stopping will stop early)
NUM_CLASSES = 3               # High, Medium, Low

# ── Step 1: Data Augmentation ─────────────────────────────────────────
# Augmentation creates more training data from existing images
# by flipping, rotating, zooming etc.
print("📂 Loading dataset with augmentation...")

train_datagen = ImageDataGenerator(
    rescale=1./255,           # normalize pixel values 0-1
    rotation_range=20,        # rotate images up to 20 degrees
    width_shift_range=0.2,    # shift left/right
    height_shift_range=0.2,   # shift up/down
    shear_range=0.2,          # shear transformation
    zoom_range=0.2,           # zoom in/out
    horizontal_flip=True,     # flip horizontally
    fill_mode='nearest',      # fill empty pixels
    validation_split=0.2      # 20% for validation
)

# Training data
train_generator = train_datagen.flow_from_directory(
    DATASET_DIR,
    target_size=IMG_SIZE,
    batch_size=BATCH_SIZE,
    class_mode='categorical',
    subset='training',
    shuffle=True
)

# Validation data
val_generator = train_datagen.flow_from_directory(
    DATASET_DIR,
    target_size=IMG_SIZE,
    batch_size=BATCH_SIZE,
    class_mode='categorical',
    subset='validation',
    shuffle=False
)

print(f"\n✅ Classes found: {train_generator.class_indices}")
print(f"📊 Training samples   : {train_generator.samples}")
print(f"📊 Validation samples : {val_generator.samples}")

# Save class indices for Flask prediction later
class_indices = train_generator.class_indices
index_to_class = {v: k for k, v in class_indices.items()}
pickle.dump(index_to_class, open("priority_classes.pkl", "wb"))
print(f"💾 Class mapping saved: {index_to_class}")

# ── Step 2: Build CNN Model ───────────────────────────────────────────
print("\n🔧 Building CNN model...")

model = Sequential([
    # ── Block 1 ──────────────────────────────
    Conv2D(32, (3, 3), activation='relu', padding='same',
           input_shape=(IMG_SIZE[0], IMG_SIZE[1], 3)),
    BatchNormalization(),
    Conv2D(32, (3, 3), activation='relu', padding='same'),
    MaxPooling2D(2, 2),
    Dropout(0.25),

    # ── Block 2 ──────────────────────────────
    Conv2D(64, (3, 3), activation='relu', padding='same'),
    BatchNormalization(),
    Conv2D(64, (3, 3), activation='relu', padding='same'),
    MaxPooling2D(2, 2),
    Dropout(0.25),

    # ── Block 3 ──────────────────────────────
    Conv2D(128, (3, 3), activation='relu', padding='same'),
    BatchNormalization(),
    Conv2D(128, (3, 3), activation='relu', padding='same'),
    MaxPooling2D(2, 2),
    Dropout(0.25),

    # ── Classifier ───────────────────────────
    Flatten(),
    Dense(256, activation='relu'),
    BatchNormalization(),
    Dropout(0.5),
    Dense(128, activation='relu'),
    Dropout(0.3),
    Dense(NUM_CLASSES, activation='softmax')  # 3 output classes
])

model.compile(
    optimizer='adam',
    loss='categorical_crossentropy',
    metrics=['accuracy']
)

model.summary()

# ── Step 3: Callbacks ─────────────────────────────────────────────────
callbacks = [
    # Stop training if no improvement for 10 epochs
    EarlyStopping(
        monitor='val_accuracy',
        patience=10,
        restore_best_weights=True,
        verbose=1
    ),
    # Save best model automatically
    ModelCheckpoint(
        'priority_model_best.keras',
        monitor='val_accuracy',
        save_best_only=True,
        verbose=1
    )
]

# ── Step 4: Train ─────────────────────────────────────────────────────
print("\n🚀 Training started...")
history = model.fit(
    train_generator,
    epochs=EPOCHS,
    validation_data=val_generator,
    callbacks=callbacks,
    verbose=1
)

# ── Step 5: Results ───────────────────────────────────────────────────
final_train_acc = max(history.history['accuracy']) * 100
final_val_acc   = max(history.history['val_accuracy']) * 100

print(f"\n🎯 Best Training Accuracy   : {final_train_acc:.2f}%")
print(f"🎯 Best Validation Accuracy : {final_val_acc:.2f}%")

# ── Step 6: Plot accuracy graph ───────────────────────────────────────
plt.figure(figsize=(12, 4))

plt.subplot(1, 2, 1)
plt.plot(history.history['accuracy'],     label='Train Accuracy')
plt.plot(history.history['val_accuracy'], label='Val Accuracy')
plt.title('Model Accuracy')
plt.xlabel('Epoch')
plt.ylabel('Accuracy')
plt.legend()

plt.subplot(1, 2, 2)
plt.plot(history.history['loss'],     label='Train Loss')
plt.plot(history.history['val_loss'], label='Val Loss')
plt.title('Model Loss')
plt.xlabel('Epoch')
plt.ylabel('Loss')
plt.legend()

plt.tight_layout()
plt.savefig('training_results.png')
plt.show()
print("📊 Training graph saved as 'training_results.png'")

# ── Step 7: Save final model ──────────────────────────────────────────
model.save("priority_model.keras")
print("✅ Final model saved as 'priority_model.keras'")
print("\n🎉 Training complete! Files saved:")
print("   - priority_model.keras      ← main model")
print("   - priority_model_best.keras ← best checkpoint")
print("   - priority_classes.pkl      ← class labels")
print("   - training_results.png      ← accuracy graph")