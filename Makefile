.PHONY: help build up down restart logs logs-app logs-collector logs-es status health test traffic clean

help: ## Show this help message
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Available targets:'
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  %-20s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

build: ## Build the Go application
	docker-compose build go-app

up: ## Start all services
	docker-compose up -d
	@echo ""
	@echo "✅ All services started!"
	@echo ""
	@echo "Services:"
	@echo "  - Go App:        http://localhost:8080"
	@echo "  - Kibana:        http://localhost:5601"
	@echo "  - Elasticsearch: http://localhost:9200"
	@echo "  - Prometheus:    http://localhost:8889/metrics"
	@echo ""
	@echo "Wait 30-60 seconds for all services to be ready..."
	@echo "Check status with: make status"

down: ## Stop all services
	docker-compose down

down-volumes: ## Stop all services and remove volumes (deletes data)
	docker-compose down -v

restart: ## Restart all services
	docker-compose restart

logs: ## Show logs from all services
	docker-compose logs -f

logs-app: ## Show logs from Go application
	docker-compose logs -f go-app

logs-collector: ## Show logs from OTel Collector
	docker-compose logs -f otel-collector

logs-es: ## Show logs from Elasticsearch
	docker-compose logs -f elasticsearch

status: ## Check status of all services
	@docker-compose ps
	@echo ""
	@echo "Health checks:"
	@echo -n "  Elasticsearch: "
	@curl -s http://localhost:9200/_cluster/health?pretty | grep status || echo "❌ Not responding"
	@echo -n "  Kibana: "
	@curl -s http://localhost:5601/api/status | grep -q "available" && echo "✅ Available" || echo "❌ Not ready"
	@echo -n "  OTel Collector: "
	@curl -s http://localhost:8888/ > /dev/null && echo "✅ Running" || echo "❌ Not responding"
	@echo -n "  Go App: "
	@curl -s http://localhost:8080/health | grep -q "healthy" && echo "✅ Healthy" || echo "❌ Not responding"

health: ## Detailed health check
	@echo "🏥 Running health checks..."
	@echo ""
	@echo "Elasticsearch:"
	@curl -s http://localhost:9200/_cluster/health?pretty 2>/dev/null || echo "  ❌ Not available"
	@echo ""
	@echo "Kibana Status:"
	@curl -s http://localhost:5601/api/status 2>/dev/null | head -20 || echo "  ❌ Not available"
	@echo ""
	@echo "OTel Collector Metrics:"
	@curl -s http://localhost:8888/metrics 2>/dev/null | grep otelcol_receiver | head -5 || echo "  ❌ Not available"
	@echo ""
	@echo "Go App:"
	@curl -s http://localhost:8080/health 2>/dev/null || echo "  ❌ Not available"

test: ## Run a quick test request
	@echo "Testing all endpoints..."
	@curl -s http://localhost:8080/hello && echo ""
	@curl -s http://localhost:8080/api/users && echo ""
	@curl -s http://localhost:8080/api/orders && echo ""
	@curl -s http://localhost:8080/api/analytics && echo ""
	@curl -s http://localhost:8080/api/recommendations && echo ""
	@echo ""
	@echo "✅ All endpoints tested!"

traffic: ## Generate sample traffic (60 seconds)
	./generate-traffic.sh 60 2

traffic-quick: ## Generate quick traffic (30 seconds)
	./generate-traffic.sh 30 1

traffic-long: ## Generate long traffic (5 minutes)
	./generate-traffic.sh 300 2

indices: ## List all Elasticsearch indices
	@echo "Elasticsearch indices:"
	@curl -s http://localhost:9200/_cat/indices?v

clean: ## Clean up Docker resources
	docker-compose down -v
	docker system prune -f
	@echo "✅ Cleanup complete!"

rebuild: down build up ## Rebuild and restart everything

dev-up: ## Start only infrastructure (for local Go development)
	docker-compose up -d elasticsearch kibana otel-collector
	@echo ""
	@echo "✅ Infrastructure started!"
	@echo "Run your Go app locally with:"
	@echo "  OTEL_EXPORTER_OTLP_ENDPOINT=localhost:4317 go run main.go"

dev-down: ## Stop infrastructure
	docker-compose stop elasticsearch kibana otel-collector

install-deps: ## Install Go dependencies locally
	go mod download
	go mod tidy