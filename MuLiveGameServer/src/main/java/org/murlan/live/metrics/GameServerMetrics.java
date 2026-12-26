
package org.murlan.live.metrics;

import com.sun.net.httpserver.HttpServer;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.Gauge;
import io.micrometer.core.instrument.binder.jvm.ClassLoaderMetrics;
import io.micrometer.core.instrument.binder.jvm.JvmGcMetrics;
import io.micrometer.core.instrument.binder.jvm.JvmMemoryMetrics;
import io.micrometer.core.instrument.binder.system.ProcessorMetrics;
import io.micrometer.core.instrument.binder.system.UptimeMetrics;
import io.micrometer.prometheusmetrics.PrometheusConfig;
import io.micrometer.prometheusmetrics.PrometheusMeterRegistry;
import org.murlan.live.protocol.api.Resp;

import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.atomic.AtomicInteger;

public enum GameServerMetrics implements AutoCloseable {
    INSTANCE;

    private final PrometheusMeterRegistry registry;

    private final AtomicInteger activeConnections = new AtomicInteger();
    private final Counter messagesReceived;
    private final Counter messagesSent;

    private HttpServer httpServer;

    GameServerMetrics() {
        this.registry = new PrometheusMeterRegistry(PrometheusConfig.DEFAULT);

        // JVM metrics
        new JvmMemoryMetrics().bindTo(registry);
        new JvmGcMetrics().bindTo(registry);
        new ProcessorMetrics().bindTo(registry);
        new ClassLoaderMetrics().bindTo(registry);
        new UptimeMetrics().bindTo(registry);

        // WebSocket metrics
        this.messagesReceived = Counter.builder("websocket.messages.received")
                .description("Total number of incoming WebSocket messages")
                .register(registry);

        this.messagesSent = Counter.builder("websocket.messages.sent")
                .description("Total number of outgoing WebSocket messages")
                .register(registry);

        Gauge.builder("websocket.connections.active", activeConnections, AtomicInteger::get)
                .description("Number of currently open WebSocket connections")
                .register(registry);
    }

    public void connectionOpened() {
        activeConnections.incrementAndGet();
    }

    public void connectionClosed() {
        activeConnections.decrementAndGet();
    }

    public void messageReceived() {
        messagesReceived.increment();
    }

    public void messageSent(int bytes, Resp resp) {
        messagesSent.increment();
        Counter.builder("mulive.websocket.sent.bytes")
                .tag("event", resp.getClass().getSimpleName())
                .register(registry)
                .increment(bytes);
    }

    public void startHttpServer(String host, int port) throws IOException {
        httpServer = HttpServer.create(new InetSocketAddress(host, port), 0);

        httpServer.createContext("/metrics", exchange -> {
            byte[] response = registry.scrape().getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().set(
                    "Content-Type",
                    "text/plain; version=0.0.4; charset=utf-8"
            );

            exchange.sendResponseHeaders(200, response.length);
            try (OutputStream output = exchange.getResponseBody()) {
                output.write(response);
            }
        });

        httpServer.start();
    }

    @Override
    public void close() {
        if (httpServer != null) {
            httpServer.stop(1);
        }
        registry.close();
    }
}
