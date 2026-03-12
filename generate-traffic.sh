#!/bin/bash

# Traffic Generator for OpenTelemetry Demo
# This script generates realistic traffic to test the observability stack

set -e

BASE_URL="http://localhost:8080"
DURATION=${1:-60}  # Default to 60 seconds
DELAY=${2:-2}      # Default to 2 seconds between requests

echo "🚀 Starting traffic generator..."
echo "Duration: ${DURATION} seconds"
echo "Delay between requests: ${DELAY} seconds"
echo ""

# Color codes
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if the app is running
if ! curl -s "${BASE_URL}/health" > /dev/null 2>&1; then
    echo -e "${RED}❌ Error: Application is not running at ${BASE_URL}${NC}"
    echo "Please start the application first:"
    echo "  docker-compose up -d"
    exit 1
fi

echo -e "${GREEN}✅ Application is running${NC}"
echo ""

# Endpoints to test
ENDPOINTS=(
    "/hello"
    "/api/data"
)

start_time=$(date +%s)
request_count=0
success_count=0
error_count=0

echo "Generating traffic... (Press Ctrl+C to stop)"
echo "─────────────────────────────────────────────"

while true; do
    current_time=$(date +%s)
    elapsed=$((current_time - start_time))

    if [ $elapsed -ge $DURATION ]; then
        break
    fi

    # Pick a random endpoint
    endpoint=${ENDPOINTS[$RANDOM % ${#ENDPOINTS[@]}]}

    # Make request and capture response code
    http_code=$(curl -s -o /dev/null -w "%{http_code}" "${BASE_URL}${endpoint}")
    request_count=$((request_count + 1))

    if [ "$http_code" -eq 200 ]; then
        success_count=$((success_count + 1))
        echo -e "${GREEN}✓${NC} [${request_count}] ${BLUE}${endpoint}${NC} → ${http_code}"
    else
        error_count=$((error_count + 1))
        echo -e "${RED}✗${NC} [${request_count}] ${BLUE}${endpoint}${NC} → ${http_code}"
    fi

    sleep $DELAY
done

echo ""
echo "─────────────────────────────────────────────"
echo -e "${YELLOW}📊 Traffic Generation Complete${NC}"
echo ""
echo "Statistics:"
echo "  Total Requests:    $request_count"
echo "  Successful (200):  $success_count"
echo "  Errors (5xx):      $error_count"
echo "  Success Rate:      $(awk "BEGIN {printf \"%.2f\", ($success_count/$request_count)*100}")%"
echo "  Duration:          ${elapsed}s"
echo ""
echo "View your data in Kibana: http://localhost:5601"
```

## **8. .gitignore**
```
# Binaries
*.exe
*.exe~
*.dll
*.so
*.dylib
server

# Test binary, built with `go test -c`
*.test

# Output of the go coverage tool
*.out

# Dependency directories

# Go workspace file
go.work

# IDE
*.swp
*.swo
*~

# OS
.DS_Store
Thumbs.db

# Docker
.env
#!/bin/bash

# Traffic Generator for OpenTelemetry Demo
# This script generates realistic traffic to test the observability stack

set -e

BASE_URL="http://localhost:8080"
DURATION=${1:-60}  # Default to 60 seconds
DELAY=${2:-2}      # Default to 2 seconds between requests

echo "🚀 Starting traffic generator..."
echo "Duration: ${DURATION} seconds"
echo "Delay between requests: ${DELAY} seconds"
echo ""

# Color codes
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if the app is running
if ! curl -s "${BASE_URL}/health" > /dev/null 2>&1; then
    echo -e "${RED}❌ Error: Application is not running at ${BASE_URL}${NC}"
    echo "Please start the application first:"
    echo "  docker-compose up -d"
    exit 1
fi

echo -e "${GREEN}✅ Application is running${NC}"
echo ""

# Endpoints to test
ENDPOINTS=(
    "/hello"
    "/api/users"
    "/api/orders"
    "/api/analytics"
    "/api/recommendations"
)

start_time=$(date +%s)
request_count=0
success_count=0
error_count=0

echo "Generating traffic... (Press Ctrl+C to stop)"
echo "─────────────────────────────────────────────"

while true; do
    current_time=$(date +%s)
    elapsed=$((current_time - start_time))

    if [ $elapsed -ge $DURATION ]; then
        break
    fi

    # Pick a random endpoint
    endpoint=${ENDPOINTS[$RANDOM % ${#ENDPOINTS[@]}]}

    # Make request and capture response code
    http_code=$(curl -s -o /dev/null -w "%{http_code}" "${BASE_URL}${endpoint}")
    request_count=$((request_count + 1))

    if [ "$http_code" -eq 200 ]; then
        success_count=$((success_count + 1))
        echo -e "${GREEN}✓${NC} [${request_count}] ${BLUE}${endpoint}${NC} → ${http_code}"
    else
        error_count=$((error_count + 1))
        echo -e "${RED}✗${NC} [${request_count}] ${BLUE}${endpoint}${NC} → ${http_code}"
    fi

    sleep $DELAY
done

echo ""
echo "─────────────────────────────────────────────"
echo -e "${YELLOW}📊 Traffic Generation Complete${NC}"
echo ""
echo "Statistics:"
echo "  Total Requests:    $request_count"
echo "  Successful (200):  $success_count"
echo "  Errors (5xx):      $error_count"
echo "  Success Rate:      $(awk "BEGIN {printf \"%.2f\", ($success_count/$request_count)*100}")%"
echo "  Duration:          ${elapsed}s"
echo ""
echo "View your data in Kibana: http://localhost:5601"
```

## **8. .gitignore**
```
# Binaries
*.exe
*.exe~
*.dll
*.so
*.dylib
server

# Test binary, built with `go test -c`
*.test

# Output of the go coverage tool
*.out

# Dependency directories

# Go workspace file
go.work

# IDE
*.swp
*.swo
*~

# OS
.DS_Store
Thumbs.db

# Docker
.env
