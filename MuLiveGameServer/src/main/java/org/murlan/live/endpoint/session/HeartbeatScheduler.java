package org.murlan.live.endpoint.session;

import jakarta.websocket.Session;
import org.apache.logging.log4j.LogManager;
import org.apache.logging.log4j.Logger;
import org.murlan.live.endpoint.EndpointHelper;
import org.murlan.live.endpoint.MuliveCloseReason;
import org.murlan.live.protocol.config.ProtocolConfig;

import java.nio.ByteBuffer;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

/**
 * Heartbeat scheduler for WebSocket ping pongs with the active clients.
 * Closes
 */
public class HeartbeatScheduler implements AutoCloseable {
    private static final Logger log = LogManager.getLogger(HeartbeatScheduler.class);

    private final RoomHandler roomHandler;
    private final EndpointHelper endpointHelper;

    private final long heartbeatIntervalMillis;
    private final long pongTimeoutMillis;

    private static final ScheduledExecutorService scheduler = Executors.newSingleThreadScheduledExecutor(r -> {
        Thread t = new Thread(r, "ws-heartbeat");
        t.setDaemon(true);
        return t;
    });

    public HeartbeatScheduler(ProtocolConfig config, RoomHandler roomHandler, EndpointHelper endpointHelper) {
        this.roomHandler = roomHandler;
        this.endpointHelper = endpointHelper;
        this.heartbeatIntervalMillis = config.getMulive_heartbeat_interval();
        this.pongTimeoutMillis = 3 * config.getMulive_nginx_proxy_read_timeout();
    }

    public void start() {
        scheduler.scheduleWithFixedDelay(
                this::sendHeartbeats,
                this.heartbeatIntervalMillis,
                this.heartbeatIntervalMillis,
                TimeUnit.MILLISECONDS
        );
    }

    private void sendHeartbeats() {
        try {
            long now = System.currentTimeMillis();
            for (PlayerSession playerSession : roomHandler.getAllSessions()) {
                Session session = playerSession.getSession();
                if (!session.isOpen()) {
                    continue;
                }

                try {
                    Long lastPong = playerSession.getProperty(PlayerSessionProperty.LAST_PONG);
                    if (lastPong != null && now - lastPong > this.pongTimeoutMillis) {
                        log.info("No pong from session {}, closing", session.getId());
                        endpointHelper.closeWithErrorMessage(session, MuliveCloseReason.PING_TIMEOUT);
                        continue;
                    }
                    session.getAsyncRemote().sendPing(ByteBuffer.allocate(0));
                } catch (Exception e) {
                    log.warn("Heartbeat failed for session {}", session.getId(), e);
                }
            }
        } catch (Throwable t) {
            log.error("Heartbeat run failed", t);
        }
    }

    @Override
    public void close() {
        scheduler.shutdown();
    }
}
