package org.murlan.um.config;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

@Component
public class MuliveHeaderInterceptor implements HandlerInterceptor {
    @Value("${mulive.gameserver.secret.header}")
    private String gameServerSecretHeader;

    @Value("${mulive.gameserver.secret.header.val}")
    private String gameServerSecretHeaderVal;

    @Override
    public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) throws Exception {
        String headerValue = request.getHeader(gameServerSecretHeader);

        if (headerValue == null || !MessageDigest.isEqual(
                headerValue.getBytes(StandardCharsets.UTF_8),
                gameServerSecretHeaderVal.getBytes(StandardCharsets.UTF_8)
        )) {
            response.sendError(HttpStatus.UNAUTHORIZED.value(), "Missing or invalid header");
            return false;
        }

        return true;
    }
}
