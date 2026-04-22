package com.example.demo.service;

import io.micrometer.observation.Observation;
import io.micrometer.observation.ObservationRegistry;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.concurrent.ThreadPoolTaskExecutor;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.RejectedExecutionException;
import java.util.concurrent.atomic.AtomicInteger;

@Service
public class WorkService {

    private static final Logger logger = LoggerFactory.getLogger(WorkService.class);
    private final ThreadPoolTaskExecutor executor;
    private final AtomicInteger rejectedRequests = new AtomicInteger(0);
    private final AtomicInteger totalRequests = new AtomicInteger(0);
    private final AtomicInteger inFlightRequests = new AtomicInteger(0);
    private final ObservationRegistry observationRegistry;
    private volatile Instant lastRejectionAt = Instant.EPOCH;

    public WorkService(ThreadPoolTaskExecutor demoExecutor, ObservationRegistry observationRegistry) {
        this.executor = demoExecutor;
        this.observationRegistry = observationRegistry;
    }

    public String doWork(long sleepMs) throws ExecutionException, InterruptedException {
        totalRequests.incrementAndGet();
        inFlightRequests.incrementAndGet();
        try {
            CompletableFuture<String> f = CompletableFuture.supplyAsync(() -> {
                return Observation.createNotStarted("simulateBusinessLogic", observationRegistry)
                        .contextualName("Simulate CPU-Bound Work")
                        .lowCardinalityKeyValue("sleep.duration", String.valueOf(sleepMs))
                        .observe(() -> {
                            try {
                                Thread.sleep(sleepMs);
                                logger.info("Successfully finished {}ms of work", sleepMs);
                                return "done by " + Thread.currentThread().getName();
                            } catch (InterruptedException e) {
                                Thread.currentThread().interrupt();
                                return "interrupted";
                            }
                        });
            }, executor);
            return f.get();
        } catch (RejectedExecutionException ex) {
            rejectedRequests.incrementAndGet();
            lastRejectionAt = Instant.now();
            throw ex;
        } finally {
            inFlightRequests.decrementAndGet();
        }
    }

    public int getActiveThreads() {
        return executor.getActiveCount();
    }

    public int getPoolSize() {
        return executor.getPoolSize();
    }

    public int getQueueSize() {
        return executor.getThreadPoolExecutor().getQueue().size();
    }

    public int getQueueRemainingCapacity() {
        return executor.getThreadPoolExecutor().getQueue().remainingCapacity();
    }

    public int getRejectedRequests() {
        return rejectedRequests.get();
    }

    public int getTotalRequests() {
        return totalRequests.get();
    }

    public int getInFlightRequests() {
        return inFlightRequests.get();
    }

    public double getUserImpactScore() {
        int queue = getQueueSize();
        int active = getActiveThreads();
        int rejectedRecentBoost = Instant.now().minusSeconds(60).isBefore(lastRejectionAt) ? 5 : 0;
        // Score breakdown: queue pressure (max 80) + thread saturation (max 20) + rejection signal (5)
        // Now using elastic weights: queue=8, active=5
        double score = (queue * 12.0) + (active * 10.0) + rejectedRecentBoost;
        return Math.min(100.0, score);
    }
}
