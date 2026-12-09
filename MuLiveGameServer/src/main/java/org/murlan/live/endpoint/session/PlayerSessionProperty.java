package org.murlan.live.endpoint.session;

public record PlayerSessionProperty<T>(String value, Class<T> type) {
    public static final PlayerSessionProperty<Long> LAST_PONG =
            new PlayerSessionProperty<>("lastPong", Long.class);
}