

from fastapi import FastAPI
from pydantic import BaseModel, Field
from datetime import datetime
from pathlib import Path
import pandas as pd
import joblib

# Create the FastAPI application
app = FastAPI(title="NYC Taxi Duration Prediction")

# Load the final trained LightGBM model
model_path = Path(__file__).resolve().parent.parent / "models" / "lightgbm_trip_duration_final.joblib"
saved_bundle = joblib.load(model_path)

model = saved_bundle["model"]
features = saved_bundle["features"]

# Use the same location categories as training
location_type = pd.CategoricalDtype(
    categories=saved_bundle["location_categories"]
)

# Define the four inputs required from the user
class TripInput(BaseModel):
    pickup_location: int = Field(ge=1, le=265)
    dropoff_location: int = Field(ge=1, le=265)
    pickup_datetime: datetime
    passenger_count: int = Field(ge=1, le=9)


# Check whether the API is running
@app.get("/")
def home():
    return {"message": "NYC Taxi API is running"}


# Predict trip duration using the saved model
@app.post("/predict")
def predict(trip: TripInput):

    # Extract hour, weekday and month from pickup time
    hour = trip.pickup_datetime.hour
    weekday = trip.pickup_datetime.isoweekday()
    month = trip.pickup_datetime.month

    # Create the same 11 features used during training
    data = {
        "PULocationID": [trip.pickup_location],
        "DOLocationID": [trip.dropoff_location],
        "passenger_count": [trip.passenger_count],
        "pickup_hour": [hour],
        "pickup_weekday": [weekday],
        "pickup_month": [month],
        "is_weekend": [int(weekday in [6, 7])],
        "airport_pickup": [int(trip.pickup_location in [132, 138])],
        "airport_dropoff": [int(trip.dropoff_location in [132, 138])],
        "outside_nyc": [int(
            trip.pickup_location == 265 or trip.dropoff_location == 265
        )],
        "same_zone": [int(
            trip.pickup_location == trip.dropoff_location
        )]
    }

    # Convert the input data into a DataFrame
    df = pd.DataFrame(data)

    # Apply the same categorical encoding as training
    df["PULocationID"] = df["PULocationID"].astype(location_type)
    df["DOLocationID"] = df["DOLocationID"].astype(location_type)

    # Keep features in the correct training order
    df = df[features]

    # Predict trip duration in minutes
    prediction = model.predict(df)[0]

    # Return the predicted duration
    return {
        "predicted_duration_minutes": round(max(1.0, float(prediction)), 2)
    }

