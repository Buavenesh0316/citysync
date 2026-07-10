import pandas as pd
from sklearn.feature_extraction.text import CountVectorizer
from sklearn.naive_bayes import MultinomialNB
import pickle

# Sample training data
data = [
("road repair needed", "Road"),
("pothole in road", "Road"),
("road damaged badly", "Road"),
("broken road condition", "Road"),
("road full of holes", "Road"),

("water leakage", "Water"),
("pipe broken", "Water"),
("water pipe leak", "Water"),
("no water supply", "Water"),

("street light not working", "Electricity"),
("power cut issue", "Electricity"),
("no electricity", "Electricity"),

("garbage overflow", "Sanitation"),
("waste not collected", "Sanitation"),
("dustbin full", "Sanitation"),
]

# ✅ FIX HERE
df = pd.DataFrame(data, columns=["text", "category"])

# Convert text
vectorizer = CountVectorizer()
X = vectorizer.fit_transform(df["text"])

# Train model
model = MultinomialNB()
model.fit(X, df["category"])

# Save
pickle.dump(model, open("ai_model.pkl", "wb"))
pickle.dump(vectorizer, open("vectorizer.pkl", "wb"))

print("Model trained successfully!")