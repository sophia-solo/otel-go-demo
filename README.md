# OpenTelemetry Go Demo with Elasticsearch

A complete demonstration of OpenTelemetry instrumentation in Go, with traces, metrics, and logs exported to Elasticsearch via an OpenTelemetry Collector.

## 📋 Table of Contents

- [Architecture](#architecture)
- [Features](#features)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Project Structure](#project-structure)
- [Testing the Application](#testing-the-application)
- [Viewing Data in Kibana](#viewing-data-in-kibana)
- [Configuration](#configuration)
- [Troubleshooting](#troubleshooting)

## 🏗️ Architecture

```
┌─────────────┐      OTLP/gRPC       ┌──────────────────┐      HTTP      ┌───────────────┐
│   Go App    │ ──────────────────>  │ OTel Collector   │ ────────────>  │ Elasticsearch │
│  (Port 8080)│                      │  (Port 4317)     │                │  (Port 9200)  │
└─────────────┘                      └──────────────────┘                └───────────────┘
                                              │                                    │
                                              │                                    │
                                              v                                    v
                                     ┌──────────────────┐                ┌───────────────┐
                                     │   Prometheus     │                │    Kibana     │
                                     │  (Port 8889)     │                │  (Port 5601)  │
                                     └──────────────────┘                └───────────────┘
```

**Flow:**
1. Go application generates traces, metrics, and logs
2. Telemetry data sent via OTLP (gRPC) to OTel Collector
3. Collector processes and exports to Elasticsearch
4. Kibana provides visualization of all telemetry data

## ✨ Features

- **Full OpenTelemetry Instrumentation:**
  - Distributed tracing with automatic context propagation
  - Custom metrics (counters, histograms, up-down counters)
  - Structured logging with trace correlation

- **Simulated Microservice Behaviors:**
  - Multiple API endpoints
  - Database query simulation with varying latencies
  - Complex calculation workflows
  - Random error injection
  - Slow query detection

- **Complete Observability Stack:**
  - Elasticsearch for data storage
  - Kibana for visualization and analysis
  - Prometheus metrics endpoint
  - OTel Collector for data processing

## 📦 Prerequisites

- **Docker** (version 20.10+)
- **Docker Compose** (version 2.0+)
- **Go** (1.21+) - Only if you want to run locally without Docker
- At least **4GB of free RAM** for Elasticsearch

## 🚀 Quick Start

### 1. Clone or Create the Project

If you're starting fresh, create a directory with all the files from this repository:

```bash
mkdir otel-go-demo
cd otel-go-demo
git clone https://github.com/sophia-solo/otel-go-demo.git
```

### 2. Start the Stack

```bash
docker-compose up -d
```

This will start:
- Elasticsearch (9200)
- Kibana (5601)
- OpenTelemetry Collector (4317, 4318, 8889)
- Go Application (8080)

### 3. Wait for Services to be Ready

```bash
# Check service health
docker-compose ps

# View logs
docker-compose logs -f
```

Wait until you see:
- Elasticsearch: `"Active license is now [BASIC]"`
- Kibana: `"Kibana is now available"`
- OTel Collector: Successfully connected
- Go App: `"Server starting on :8080"`

This usually takes 30-60 seconds.

### 4. Verify the Setup

```bash
# Check Elasticsearch
curl http://localhost:9200

# Check OTel Collector health
curl http://localhost:8888/

# Check Go app health
curl http://localhost:8080/health
```

## 📁 Project Structure

```
otel-go-demo/
├── main.go                      # Go application with OTel instrumentation
├── go.mod                       # Go module dependencies
├── go.sum                       # Go module checksums (generated)
├── Dockerfile                   # Multi-stage Docker build for Go app
├── docker-compose.yml           # Complete stack orchestration
├── otel-collector-config.yaml   # OTel Collector pipeline configuration
├── .gitignore                   # Git ignore rules
└── README.md                    # This file
```

## 🧪 Testing the Application

### Generate Traffic

Use the included script to generate sample traffic:

```bash
# Simple test
curl http://localhost:8080/hello

# Hit all endpoints
for i in {1..10}; do
  curl http://localhost:8080/hello
  curl http://localhost:8080/api/users
  curl http://localhost:8080/api/orders
  curl http://localhost:8080/api/analytics
  curl http://localhost:8080/api/recommendations
  sleep 1
done
```

### Generate Continuous Load

```bash
# Run in a loop (press Ctrl+C to stop)
while true; do
  curl -s http://localhost:8080/hello > /dev/null
  curl -s http://localhost:8080/api/users > /dev/null
  curl -s http://localhost:8080/api/orders > /dev/null
  curl -s http://localhost:8080/api/analytics > /dev/null
  curl -s http://localhost:8080/api/recommendations > /dev/null
  sleep 2
done
```

### Using ApacheBench (if installed)

```bash
# Send 1000 requests with 10 concurrent connections
ab -n 1000 -c 10 http://localhost:8080/api/users
```

## 📊 Viewing Data in Kibana

### 1. Access Kibana

Open your browser and go to: **http://localhost:5601**

### 2. Create Data Views

#### For Traces:
1. Go to **Stack Management** → **Data Views**
2. Click **Create data view**
3. Name: `traces`
4. Index pattern: `traces*`
5. Timestamp field: `@timestamp`
6. Click **Save data view**

#### For Logs:
1. Create another data view
2. Name: `logs`
3. Index pattern: `logs*`
4. Timestamp field: `@timestamp`

#### For Metrics:
1. Create another data view
2. Name: `metrics`
3. Index pattern: `metrics*`
4. Timestamp field: `@timestamp`

### 3. Explore Your Data

#### View Traces:
1. Go to **Discover**
2. Select the `traces` data view
3. Adjust time range (last 15 minutes)
4. Search for specific traces:
   - `trace.id: *` - All traces
   - `span.kind: "server"` - Server spans
   - `user.id: "user-001"` - Traces for specific user
   - `db.operation: "SELECT"` - Database queries

#### View Logs:
1. Go to **Discover**
2. Select the `logs` data view
3. Search for logs:
   - `severity_text: "ERROR"` - Error logs
   - `body: "Processing"` - Logs containing "Processing"
   - `attributes.user_id: "user-001"` - Logs for specific user

#### View Metrics:
1. Go to **Discover**
2. Select the `metrics` data view
3. View metric data:
   - `metric.name: "http.server.requests"` - Request counts
   - `metric.name: "http.server.duration"` - Request duration

### 4. Create Visualizations

#### Request Rate Dashboard:
1. Go to **Visualize Library** → **Create visualization**
2. Choose **Lens**
3. Select `metrics` data view
4. Add `http.server.requests` metric
5. Group by `attributes.http.route`
6. Change to **Line** chart
7. Save as "Request Rate by Endpoint"

#### Trace Duration:
1. Create new **Lens** visualization
2. Select `traces` data view
3. Add **Average** of `duration_nano` / 1000000 (to convert to ms)
4. Group by `attributes.http.route`
5. Save as "Average Response Time"

#### Error Rate:
1. Create **Lens** visualization
2. Select `logs` data view
3. Filter: `severity_text: "ERROR"`
4. Count documents
5. Save as "Error Count Over Time"

### 5. Search Examples

Here are some useful KQL (Kibana Query Language) queries:

```kql
# Find slow database queries
db.slow_query: true

# Find errors with context
severity_text: "ERROR" AND attributes.error: *

# Find traces for specific user
user.id: "user-001"

# Find requests to specific endpoint
attributes.http.route: "/api/orders"

# Find low confidence calculations
attributes.calculation.warning: "low_confidence"

# Find traces with multiple spans
span_count > 5
```

## ⚙️ Configuration

### Environment Variables

You can customize the application by modifying `docker-compose.yml`:

```yaml
go-app:
  environment:
    - OTEL_EXPORTER_OTLP_ENDPOINT=otel-collector:4317
    - OTEL_SERVICE_NAME=demo-go-service
```

### OpenTelemetry Collector

Edit `otel-collector-config.yaml` to customize:
- Batch size and timeout
- Memory limits
- Elasticsearch endpoints
- Additional exporters

### Elasticsearch Memory

If you have more RAM available, increase Elasticsearch memory:

```yaml
elasticsearch:
  environment:
    - "ES_JAVA_OPTS=-Xms1g -Xmx1g"  # Increase from 512m to 1g
```

## 🔧 Troubleshooting

### Services Won't Start

```bash
# Check if ports are available
netstat -tuln | grep -E '5601|9200|8080|4317'

# Check Docker resources
docker system df
docker system prune  # Clean up if needed
```

### Elasticsearch Health Issues

```bash
# Check Elasticsearch logs
docker logs elasticsearch

# Check cluster health
curl http://localhost:9200/_cluster/health?pretty

# Reset if needed
docker-compose down -v
docker-compose up -d
```

### No Data in Kibana

```bash
# Check OTel Collector logs
docker logs otel-collector

# Verify app is sending data
docker logs go-app

# Check indices in Elasticsearch
curl http://localhost:9200/_cat/indices?v

# Manually test the app
curl http://localhost:8080/hello
```

### OTel Collector Connection Issues

```bash
# Check if collector is receiving data
curl http://localhost:8888/metrics | grep otelcol_receiver

# Check collector health
docker exec otel-collector wget -q -O- http://localhost:8888/

# Restart collector
docker-compose restart otel-collector
```

### View All Logs at Once

```bash
docker-compose logs -f --tail=100
```

## 📝 Development

### Running Locally (Without Docker)

1. Start only Elasticsearch, Kibana, and OTel Collector:
```bash
docker-compose up -d elasticsearch kibana otel-collector
```

2. Run the Go app locally:
```bash
go mod download
OTEL_EXPORTER_OTLP_ENDPOINT=localhost:4317 go run main.go
```

### Modifying the Code

1. Make changes to `main.go`
2. Rebuild and restart:
```bash
docker-compose up -d --build go-app
```

### Adding More Endpoints

Edit `main.go` and add new handlers:

```go
http.Handle("/api/newendpoint", otelhttp.NewHandler(
    http.HandlerFunc(handleNewEndpoint),
    "newendpoint-endpoint"
))
```

## 🛑 Stopping the Stack

```bash
# Stop all services
docker-compose down

# Stop and remove volumes (deletes all data)
docker-compose down -v
```

## 📚 Additional Resources

- [OpenTelemetry Go Documentation](https://opentelemetry.io/docs/instrumentation/go/)
- [OpenTelemetry Collector](https://opentelemetry.io/docs/collector/)
- [Elasticsearch Documentation](https://www.elastic.co/guide/en/elasticsearch/reference/current/index.html)
- [Kibana Guide](https://www.elastic.co/guide/en/kibana/current/index.html)

## 📄 License

This is a demo project for educational purposes.

## 🤝 Contributing

Feel free to submit issues and enhancement requests!
