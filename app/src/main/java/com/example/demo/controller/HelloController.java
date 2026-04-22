package com.example.demo.controller;

import com.example.demo.service.WorkService;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.RejectedExecutionException;

@RestController
@RequestMapping("/api")
public class HelloController {

    private static final Logger log = LoggerFactory.getLogger(HelloController.class);
    private final WorkService workService;

    // Explicit counters — reliable Grafana signal regardless of Spring MVC uri-template resolution
    private final Counter okCounter;
    private final Counter rejectedCounter;

    public HelloController(WorkService workService, MeterRegistry registry) {
        this.workService = workService;
        this.okCounter = Counter.builder("demo_work_requests_total")
                .tag("status", "200")
                .description("Work requests completed successfully")
                .register(registry);
        this.rejectedCounter = Counter.builder("demo_work_requests_total")
                .tag("status", "429")
                .description("Work requests rejected — thread pool exhausted")
                .register(registry);
    }

    @GetMapping("/hello")
    public Map<String, Object> hello() {
        return Map.of("message", "Hello World", "service", "hello-keda-demo");
    }

    @GetMapping("/work")
    public ResponseEntity<Map<String, Object>> work(@RequestParam(defaultValue = "10000") long sleepMs) {
        log.info("Received request /api/work sleepMs={}", sleepMs);
        try {
            String result = workService.doWork(sleepMs);
            okCounter.increment();
            log.info("Work completed sleepMs={} result={}", sleepMs, result);
            return ResponseEntity.ok(Map.of(
                    "status", "ok",
                    "result", result,
                    "sleepMs", sleepMs,
                    "userImpact", workService.getUserImpactScore()
            ));
        } catch (RejectedExecutionException ex) {
            rejectedCounter.increment();
            log.warn("Thread pool exhausted — 429 returned (queue={}, active={})",
                    workService.getQueueSize(), workService.getActiveThreads());
            return ResponseEntity.status(HttpStatus.TOO_MANY_REQUESTS)
                    .body(Map.of(
                            "status", "rejected",
                            "message", "Thread pool exhausted — scale-out needed",
                            "userImpact", workService.getUserImpactScore(),
                            "queueBacklog", workService.getQueueSize(),
                            "activeThreads", workService.getActiveThreads()));
        } catch (ExecutionException | InterruptedException ex) {
            Thread.currentThread().interrupt();
            log.error("Request failed due to interruption", ex);
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(Map.of("status", "error", "message", "Execution interrupted",
                            "userImpact", workService.getUserImpactScore()));
        }
    }

    @GetMapping("/status")
    public Map<String, Object> status() {
        return Map.of(
                "activeThreads", workService.getActiveThreads(),
                "queueBacklog", workService.getQueueSize(),
                "rejectedRequests", workService.getRejectedRequests(),
                "inflightRequests", workService.getInFlightRequests(),
                "userImpact", workService.getUserImpactScore()
        );
    }
}
