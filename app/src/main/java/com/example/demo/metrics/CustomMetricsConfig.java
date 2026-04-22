package com.example.demo.metrics;

import com.example.demo.service.WorkService;
import io.micrometer.core.instrument.Gauge;
import io.micrometer.core.instrument.MeterRegistry;
import jakarta.annotation.PostConstruct;
import org.springframework.stereotype.Component;

@Component
public class CustomMetricsConfig {

    private final MeterRegistry registry;
    private final WorkService workService;

    public CustomMetricsConfig(MeterRegistry registry, WorkService workService) {
        this.registry = registry;
        this.workService = workService;
    }

    @PostConstruct
    public void bind() {
        Gauge.builder("demo_active_threads", workService, WorkService::getActiveThreads).register(registry);
        Gauge.builder("demo_pool_size", workService, WorkService::getPoolSize).register(registry);
        Gauge.builder("demo_queue_backlog", workService, WorkService::getQueueSize).register(registry);
        Gauge.builder("demo_queue_remaining_capacity", workService, WorkService::getQueueRemainingCapacity).register(registry);
        Gauge.builder("demo_rejected_requests_total", workService, WorkService::getRejectedRequests).register(registry);
        Gauge.builder("demo_total_requests", workService, WorkService::getTotalRequests).register(registry);
        Gauge.builder("demo_inflight_requests", workService, WorkService::getInFlightRequests).register(registry);
        Gauge.builder("demo_user_impact_score", workService, WorkService::getUserImpactScore).register(registry);
    }
}
