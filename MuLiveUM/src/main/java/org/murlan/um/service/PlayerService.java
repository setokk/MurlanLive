package org.murlan.um.service;

import jakarta.mail.MessagingException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.murlan.um.core.ranking.Rank;
import org.murlan.um.core.ranking.Rating;
import org.murlan.um.error.BusinessLogicException;
import org.murlan.um.model.PlayerEmailVerificationEntity;
import org.murlan.um.model.PlayerEntity;
import org.murlan.um.model.PlayerResetPasswordEntity;
import org.murlan.um.model.ProfileIconEntity;
import org.murlan.um.model.dto.PlayerDetailsDto;
import org.murlan.um.model.view.PlayerDetailsView;
import org.murlan.um.model.dto.PlayerDto;
import org.murlan.um.repository.PlayerEmailVerificationRepository;
import org.murlan.um.repository.PlayerRepository;
import org.murlan.um.repository.PlayerResetPasswordEntityRepository;
import org.murlan.um.repository.ProfileIconRepository;
import org.murlan.um.security.TokenGenerator;
import org.murlan.um.service.param.LoginPlayerParam;
import org.murlan.um.service.param.RegisterPlayerParam;
import org.murlan.um.service.param.UpdatePlayerInfoParam;
import org.murlan.um.util.DateUtils;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.ClassPathResource;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.concurrent.ExecutorService;

@Slf4j
@Service
@RequiredArgsConstructor
public class PlayerService {
    @Value("${mulive.email-verification-required:true}")
    private boolean isEmailVerificationRequired;

    @Value("${mulive.password-hashing-required:true}")
    private boolean hashingRequired;

    private final PlayerRepository playerRepository;
    private final PlayerResetPasswordEntityRepository resetPasswordRepository;
    private final PlayerEmailVerificationRepository emailVerificationRepository;
    private final ProfileIconRepository profileIconRepository;
    private final PasswordEncoder passwordEncoder;
    private final AuthService authService;
    private final TokenGenerator tokenGenerator;
    private final EmailTemplateService emailTemplateService;
    private final EmailService emailService;

    private final ExecutorService executor;

    @Transactional
    public PlayerDto loginPlayer(LoginPlayerParam param) {
        PlayerEntity player = playerRepository
                .findPlayerByUsernameOrEmail(param.usernameOrEmail())
                .orElseThrow(() -> new BusinessLogicException(HttpStatus.NOT_FOUND, "Invalid credentials"));

        String actualHashedPassword = player.getPassword();
        boolean isValidCredentials = matches(param.password(), actualHashedPassword);
        if (!isValidCredentials) {
            throw new BusinessLogicException(HttpStatus.NOT_FOUND, "Invalid credentials");
        }

        if (isEmailVerificationRequired && !player.isVerified()) {
            throw new BusinessLogicException(HttpStatus.FORBIDDEN, "Player is not verified");
        }

        return PlayerDto.fromPlayer(player);
    }

    @Transactional
    public Optional<PlayerDto> registerPlayer(RegisterPlayerParam param) {
        boolean usernameExists = playerRepository.findPlayerByUsername(param.username()).isPresent();
        if (usernameExists) {
            throw new BusinessLogicException(HttpStatus.CONFLICT, "Player with username: " + param.username() + " exists");
        }

        boolean emailExists = param.email() != null && playerRepository.findPlayerByEmail(param.email()).isPresent();
        if (emailExists) {
            throw new BusinessLogicException(HttpStatus.CONFLICT, "Player with email: " + param.email() + " exists");
        }

        PlayerEntity savedPlayer = playerRepository.save(new PlayerEntity(param.username(), encode(param.password()), param.email(), DateUtils.getLocalDateTimeNowUTC()));
        if (isEmailVerificationRequired) {
            PlayerEmailVerificationEntity emailVerification = new PlayerEmailVerificationEntity(null, tokenGenerator.generateToken(), savedPlayer);
            emailVerificationRepository.save(emailVerification);

            String verifyEmailLink = ServletUriComponentsBuilder
                    .fromCurrentContextPath()
                    .path("/api/verify-email.html")
                    .queryParam("token", emailVerification.getToken())
                    .build()
                    .toUriString();

            sendAsyncEmailVerificationEmail(verifyEmailLink, savedPlayer);
            return Optional.empty();
        } else {
            savedPlayer.setVerified(true);
        }

        return Optional.of(PlayerDto.fromPlayer(savedPlayer));
    }

    @Transactional(readOnly = true)
    public PlayerDetailsDto getPlayerDetails(Long playerId) {
        PlayerDto playerDto = authService.getAuthenticatedUser();

        long actualPlayerId = playerId == null
                ? playerDto.getId()
                : playerId;

        PlayerDetailsView playerDetailsView = playerRepository.findPlayerDetails(actualPlayerId, playerDto.getId())
                .orElseThrow(() -> new BusinessLogicException(HttpStatus.NOT_FOUND, "Player with id: " + actualPlayerId + " not found"));

        Short rank = null;
        Integer displayRating = null;
        int roomsPlayed = 0;

        if (playerDetailsView.getMu() != null) {
            Rating rating = new Rating(playerDetailsView.getMu(), playerDetailsView.getSigma(), playerDetailsView.getRoomsPlayed());
            rank = (short) Rank.of(rating).ordinal();
            displayRating = rating.displayRating();
            roomsPlayed = rating.roomsPlayed;
        }

        return new PlayerDetailsDto(
                playerDetailsView.getId(),
                playerDetailsView.getUsername(),
                playerDetailsView.getCreationDate(),
                playerDetailsView.getEmail(),
                playerDetailsView.getProfileIconId(),
                rank,
                displayRating,
                roomsPlayed,
                playerDetailsView.getTotalWins()
        );
    }

    @Transactional
    public PlayerDto blockPlayer(long playerToBlockId) {
        PlayerBlockContext context = getPlayerBlockContext(playerToBlockId);

        if (!context.blockedPlayers().contains(context.playerToBlock())) {
            context.blockedPlayers().add(context.playerToBlock());
            playerRepository.save(context.player());
        }

        return PlayerDto.fromPlayer(context.playerToBlock(), null);
    }

    @Transactional
    public PlayerDto unblockPlayer(long playerToBlockId) {
        PlayerBlockContext context = getPlayerBlockContext(playerToBlockId);

        if (context.blockedPlayers().contains(context.playerToBlock())) {
            context.blockedPlayers().remove(context.playerToBlock());
            playerRepository.save(context.player());
        }

        return PlayerDto.fromPlayer(context.playerToBlock(), null);
    }

    public List<PlayerDto> getBlockedPlayers() {
        PlayerDto playerDto = authService.getAuthenticatedUser();
        PlayerEntity player = playerRepository.findById(playerDto.getId())
                .orElseThrow(() -> new BusinessLogicException(HttpStatus.NOT_FOUND, "Requesting player with id: " + playerDto.getId() + " not found"));

        return player.getBlockedPlayers().stream()
                .map(p -> PlayerDto.fromPlayer(p, null))
                .toList();
    }

    @Transactional
    public void forgotPassword(String usernameOrEmail) {
        PlayerEntity player = playerRepository.findPlayerByUsernameOrEmail(usernameOrEmail)
                .orElseThrow(() -> new BusinessLogicException(HttpStatus.NOT_FOUND, "Username or email not found"));

        if (player.getEmail() == null) {
            throw new BusinessLogicException(HttpStatus.NOT_FOUND, "User has no email assigned");
        }

        PlayerResetPasswordEntity resetPassword = new PlayerResetPasswordEntity(
                null,
                tokenGenerator.generateToken(),
                DateUtils.getLocalDateTimeNowUTC().plusHours(12),
                player
        );
        PlayerResetPasswordEntity savedResetPassword = resetPasswordRepository.save(resetPassword);

        String resetPasswordLink = ServletUriComponentsBuilder
                .fromCurrentContextPath()
                .path("/api/reset-password.html")
                .queryParam("token", savedResetPassword.getToken())
                .build()
                .toUriString();

        String renderedHtml = emailTemplateService.render(
                EmailTemplateService.FORGOT_PASSWORD, Map.of(
                        "username", player.getUsername(),
                        "email", player.getEmail(),
                        "reset-password-link", resetPasswordLink
                ));

        String email = player.getEmail();
        executor.execute(() -> {
            try {
                emailService.sendMail(email,
                        "MuLive: Request for Password Reset",
                        renderedHtml,
                        (helper) -> helper.addInline(
                                "logo",
                                new ClassPathResource("static/api/images/logo.png"),
                                "image/png"
                        )
                );
            } catch (MessagingException e) {
                log.error("Failed to send password reset email to {}", email, e);
            }
        });
    }

    @Transactional
    public void resetPassword(String token, String newPassword) {
        PlayerResetPasswordEntity resetPassword = resetPasswordRepository.findByToken(token)
                .orElseThrow(() -> new BusinessLogicException(HttpStatus.NOT_FOUND, "Reset password token not found"));

        if (DateUtils.getLocalDateTimeNowUTC().isAfter(resetPassword.getExpiresAt())) {
            return;
        }

        PlayerEntity player = resetPassword.getPlayer();
        player.setPassword(encode(newPassword));
        playerRepository.save(player);

        resetPasswordRepository.delete(resetPassword);
    }

    @Transactional
    public void verifyEmail(String token) {
        PlayerEmailVerificationEntity emailVerification = emailVerificationRepository.findByToken(token)
                .orElseThrow(() -> new BusinessLogicException(HttpStatus.NOT_FOUND, "Email verification token not found"));

        PlayerEntity player = emailVerification.getPlayer();
        player.setVerified(true);

        emailVerificationRepository.delete(emailVerification);
    }

    @Transactional
    public void updatePlayerInfo(UpdatePlayerInfoParam param) {
        PlayerDto playerDto = authService.getAuthenticatedUser();
        PlayerEntity player = playerRepository.findById(playerDto.getId())
                .orElseThrow(() -> new BusinessLogicException(HttpStatus.NOT_FOUND, "Authenticated player not found"));

        if (profileIconRepository.findById(param.profileIconId()).isEmpty()) {
            throw new BusinessLogicException(HttpStatus.NOT_FOUND, "Profile icon with id=" + param.profileIconId() + " not found");
        }

        player.setProfileIcon(new ProfileIconEntity(param.profileIconId()));
    }

    private String encode(String rawPassword) {
        return hashingRequired
                ? passwordEncoder.encode(rawPassword)
                : rawPassword;
    }

    private boolean matches(String rawPassword, String storedPassword) {
        return hashingRequired
                ? passwordEncoder.matches(rawPassword, storedPassword)
                : rawPassword.equals(storedPassword);
    }

    private void sendAsyncEmailVerificationEmail(String verifyEmailLink, PlayerEntity player) {
        String email = player.getEmail();
        String username = player.getUsername();
        executor.execute(() -> {
            try {
                String renderedHtml = emailTemplateService.render(
                        EmailTemplateService.EMAIL_VERIFICATION, Map.of(
                                "username", username,
                                "email", email,
                                "verify-email-link", verifyEmailLink
                        ));

                emailService.sendMail(
                        email,
                        "MuLive: Verify your Email",
                        renderedHtml,
                        (helper) -> helper.addInline(
                                "logo",
                                new ClassPathResource("static/api/images/logo.png"),
                                "image/png"
                        )
                );
            } catch (MessagingException e) {
                log.error("Failed to send email verification email to {}", email, e);
            }
        });
    }

    private PlayerBlockContext getPlayerBlockContext(long playerToBlockId) {
        PlayerDto playerDto = authService.getAuthenticatedUser();
        PlayerEntity player = playerRepository.findById(playerDto.getId())
                .orElseThrow(() -> new BusinessLogicException(HttpStatus.NOT_FOUND, "Requesting player with id: " + playerDto.getId() + " not found"));

        if (playerToBlockId == playerDto.getId()) {
            throw new BusinessLogicException(HttpStatus.BAD_REQUEST, "The player to be blocked cannot be the same as the one doing the request");
        }

        PlayerEntity playerToBlock = playerRepository.findById(playerToBlockId)
                .orElseThrow(() -> new BusinessLogicException(HttpStatus.NOT_FOUND, "Player to be blocked with id: " + playerToBlockId + " not found"));

        return new PlayerBlockContext(player, playerToBlock, player.getBlockedPlayers());
    }

    private record PlayerBlockContext(
            PlayerEntity player,
            PlayerEntity playerToBlock,
            Set<PlayerEntity> blockedPlayers
    ) {}
}
