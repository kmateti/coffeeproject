# Use an official Python runtime as a parent image
FROM python:3.11-slim-buster

# Set the working directory in the container
WORKDIR /app

# Install any needed packages specified in requirements.txt
# Copy requirements.txt first to leverage Docker cache
COPY src/requirements.txt ./src/
RUN pip install --no-cache-dir -r src/requirements.txt

# Copy the rest of the application code
COPY src/sensor_data_producer.py ./src/

# Set the entrypoint to run the Python script
# Use exec form to allow Docker to handle signals correctly
ENTRYPOINT ["python", "-u", "src/sensor_data_producer.py"]
