package main

import (
	"context"
	"fmt"
	"log"
	"log/slog"
	"math/rand"
	"net/http"
	"os"
	"time"

	"go.opentelemetry.io/contrib/bridges/otelslog"
	"go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp"
	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/attribute"
	"go.opentelemetry.io/otel/exporters/otlp/otlplog/otlploggrpc"
	"go.opentelemetry.io/otel/exporters/otlp/otlpmetric/otlpmetricgrpc"
	"go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracegrpc"
	api "go.opentelemetry.io/otel/metric"
	"go.opentelemetry.io/otel/propagation"
	sdklog "go.opentelemetry.io/otel/sdk/log"
	"go.opentelemetry.io/otel/sdk/metric"
	"go.opentelemetry.io/otel/sdk/resource"
	sdktrace "go.opentelemetry.io/otel/sdk/trace"
	semconv "go.opentelemetry.io/otel/semconv/v1.24.0"
	"go.opentelemetry.io/otel/trace"
)

var (
	tracer          trace.Tracer
	logger          *slog.Logger
	requestCounter  api.Int64Counter
	requestDuration api.Float64Histogram
)

func main() {
	ctx := context.Background()

	// Get OTel endpoint (default to otel-collector:4317 for Docker)
	endpoint := getEnv("OTEL_EXPORTER_OTLP_ENDPOINT", "otel-collector:4317")

	// Initialize OpenTelemetry
	shutdown, err := initOTel(ctx, endpoint)
	if err != nil {
		log.Fatalf("Failed to initialize OpenTelemetry: %v", err)
	}
	defer shutdown(ctx)

	log.Printf("✅ OTel initialized - sending to %s", endpoint)

	// Setup routes
	http.Handle("/hello", otelhttp.NewHandler(http.HandlerFunc(handleHello), "hello"))
	http.Handle("/api/data", otelhttp.NewHandler(http.HandlerFunc(handleData), "data"))
	http.HandleFunc("/health", handleHealth)

	log.Println("🚀 Server starting on :8080")
	log.Fatal(http.ListenAndServe(":8080", nil))
}

func initOTel(ctx context.Context, endpoint string) (func(context.Context) error, error) {
	// Create resource
	res, err := resource.New(ctx,
		resource.WithAttributes(
			semconv.ServiceName("simple-go-service"),
			semconv.ServiceVersion("1.0.0"),
		),
	)
	if err != nil {
		return nil, err
	}

	// Setup Traces
	traceExporter, err := otlptracegrpc.New(ctx,
		otlptracegrpc.WithEndpoint(endpoint),
		otlptracegrpc.WithInsecure(),
	)
	if err != nil {
		return nil, err
	}

	tp := sdktrace.NewTracerProvider(
		sdktrace.WithBatcher(traceExporter),
		sdktrace.WithResource(res),
	)
	otel.SetTracerProvider(tp)
	tracer = tp.Tracer("simple-go-service")

	// Setup Logs
	logExporter, err := otlploggrpc.New(ctx,
		otlploggrpc.WithEndpoint(endpoint),
		otlploggrpc.WithInsecure(),
	)
	if err != nil {
		return nil, err
	}

	lp := sdklog.NewLoggerProvider(
		sdklog.WithProcessor(sdklog.NewBatchProcessor(logExporter)),
		sdklog.WithResource(res),
	)
	logger = slog.New(otelslog.NewHandler("simple-go-service", otelslog.WithLoggerProvider(lp)))

	// Setup Metrics
	metricExporter, err := otlpmetricgrpc.New(ctx,
		otlpmetricgrpc.WithEndpoint(endpoint),
		otlpmetricgrpc.WithInsecure(),
	)
	if err != nil {
		return nil, err
	}

	mp := metric.NewMeterProvider(
		metric.WithReader(metric.NewPeriodicReader(metricExporter)),
		metric.WithResource(res),
	)
	otel.SetMeterProvider(mp)

	meter := mp.Meter("simple-go-service")
	requestCounter, _ = meter.Int64Counter("http.requests")
	requestDuration, _ = meter.Float64Histogram("http.duration")

	// Set propagators
	otel.SetTextMapPropagator(propagation.TraceContext{})

	return func(ctx context.Context) error {
		tp.Shutdown(ctx)
		mp.Shutdown(ctx)
		lp.Shutdown(ctx)
		return nil
	}, nil
}

func handleHealth(w http.ResponseWriter, r *http.Request) {
	w.WriteHeader(http.StatusOK)
	fmt.Fprint(w, `{"status":"ok"}`)
}

func handleHello(w http.ResponseWriter, r *http.Request) {
	start := time.Now()
	ctx := r.Context()

	// Create a span
	ctx, span := tracer.Start(ctx, "process-hello")
	defer span.End()

	userID := fmt.Sprintf("user-%d", rand.Intn(100))
	span.SetAttributes(attribute.String("user.id", userID))

	// Log with context
	logger.InfoContext(ctx, "Processing request", "user_id", userID)

	// Simulate some work
	time.Sleep(time.Duration(rand.Intn(100)) * time.Millisecond)

	// Record metrics
	requestCounter.Add(ctx, 1, api.WithAttributes(
		attribute.String("endpoint", "/hello"),
	))
	requestDuration.Record(ctx, float64(time.Since(start).Milliseconds()))

	w.WriteHeader(http.StatusOK)
	fmt.Fprintf(w, "Hello, %s!", userID)
}

func handleData(w http.ResponseWriter, r *http.Request) {
	start := time.Now()
	ctx := r.Context()

	// Create a span
	ctx, span := tracer.Start(ctx, "process-data")
	defer span.End()

	doBackgroundWork(ctx, "analytics")

	// Simulate database query
	ctx, dbSpan := tracer.Start(ctx, "database-query")
	dbSpan.SetAttributes(
		attribute.String("db.operation", "SELECT"),
		attribute.String("db.table", "users"),
	)
	time.Sleep(time.Duration(rand.Intn(50)) * time.Millisecond)
	dbSpan.End()

	// Simulate occasional errors
	if rand.Float32() < 0.1 {
		logger.ErrorContext(ctx, "Data processing error")
		span.SetAttributes(attribute.Bool("error", true))
		w.WriteHeader(http.StatusInternalServerError)
		fmt.Fprint(w, `{"error":"processing failed"}`)
		return
	}

	logger.InfoContext(ctx, "Data processed successfully")

	// Record metrics
	requestCounter.Add(ctx, 1, api.WithAttributes(
		attribute.String("endpoint", "/api/data"),
	))
	requestDuration.Record(ctx, float64(time.Since(start).Milliseconds()))

	w.WriteHeader(http.StatusOK)
	fmt.Fprint(w, `{"status":"success","records":all of them!}`)
}

// Simulate background work with detailed tracing and logging
func doBackgroundWork(ctx context.Context, workType string) {
	ctx, span := tracer.Start(ctx, "background-work")
	defer span.End()

	span.SetAttributes(attribute.String("work.type", workType))
	logger.InfoContext(ctx, "Starting background work", "type", workType)

	// Simulate database operation
	queryDatabase(ctx, "SELECT", "analytics")

	// Simulate computation
	performComputation(ctx, workType)

	span.AddEvent("Work completed")
	logger.InfoContext(ctx, "Background work finished", "type", workType)
}

func queryDatabase(ctx context.Context, operation, table string) {
	ctx, span := tracer.Start(ctx, "db-query")
	defer span.End()

	// Simulate query time
	delay := time.Duration(20+rand.Intn(80)) * time.Millisecond
	time.Sleep(delay)

	rows := rand.Intn(100) + 1
	span.SetAttributes(
		attribute.String("db.operation", operation),
		attribute.String("db.table", table),
		attribute.Int("db.rows", rows),
		attribute.Int("db.duration_ms", int(delay.Milliseconds())),
	)

	logger.InfoContext(ctx, "Database query executed",
		"operation", operation,
		"table", table,
		"rows", rows,
		"duration_ms", delay.Milliseconds(),
	)

	// Detect slow queries
	if delay > 70*time.Millisecond {
		span.SetAttributes(attribute.Bool("db.slow_query", true))
		logger.WarnContext(ctx, "Slow query detected!", "duration_ms", delay.Milliseconds())
	}
}

func performComputation(ctx context.Context, compType string) {
	ctx, span := tracer.Start(ctx, "computation")
	defer span.End()

	// Simulate computation
	time.Sleep(time.Duration(30+rand.Intn(70)) * time.Millisecond)

	result := rand.Float64()
	span.SetAttributes(
		attribute.String("comp.type", compType),
		attribute.Float64("comp.result", result),
	)

	logger.InfoContext(ctx, "Computation completed", "type", compType, "result", result)

	// Warn on low confidence
	if result < 0.3 {
		span.AddEvent("Low confidence result")
		logger.WarnContext(ctx, "Low confidence computation", "result", result)
	}
}

func getEnv(key, defaultValue string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return defaultValue
}
