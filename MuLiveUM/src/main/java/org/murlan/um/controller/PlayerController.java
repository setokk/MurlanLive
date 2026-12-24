package org.murlan.um.controller;

import lombok.RequiredArgsConstructor;
import org.murlan.um.api.request.BlockPlayerRequest;
import org.murlan.um.api.request.ForgotPasswordRequest;
import org.murlan.um.api.request.LoginPlayerRequest;
import org.murlan.um.api.request.RegisterPlayerRequest;
import org.murlan.um.api.request.ResetPasswordRequest;
import org.murlan.um.api.request.UnblockPlayerRequest;
import org.murlan.um.api.request.UpdatePlayerInfoRequest;
import org.murlan.um.api.request.VerifyEmailRequest;
import org.murlan.um.auth.JwtUtils;
import org.murlan.um.controller.api.PlayersApi;
import org.murlan.um.model.dto.PlayerDetailsDto;
import org.murlan.um.model.dto.PlayerDto;
import org.murlan.um.service.PlayerService;
import org.murlan.um.service.mapper.PlayerMapper;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Optional;

@RestController
@RequiredArgsConstructor
public class PlayerController implements PlayersApi {
    private final PlayerService playerService;
    private final PlayerMapper playerMapper;

    @Override
    public ResponseEntity<String> loginPlayer(LoginPlayerRequest request) {
        PlayerDto playerDto = playerService.loginPlayer(playerMapper.toParam(request));
        return ResponseEntity.ok(JwtUtils.generateJWT(playerDto));
    }

    @Override
    public ResponseEntity<String> registerPlayer(RegisterPlayerRequest request) {
        Optional<PlayerDto> optionalPlayerDto = playerService.registerPlayer(playerMapper.toParam(request));

        String jwt = "";
        if (optionalPlayerDto.isPresent()) {
            jwt = JwtUtils.generateJWT(optionalPlayerDto.get());
        }
        return ResponseEntity.ok(jwt);
    }

    @Override
    public ResponseEntity<Void> validateJwt() {
        return ResponseEntity.ok().build();
    }

    @Override
    public ResponseEntity<PlayerDetailsDto> getPlayerDetails() {
        return ResponseEntity.ok(playerService.getPlayerDetails(null));
    }

    @Override
    public ResponseEntity<PlayerDetailsDto> getPlayerDetailsById(Long id) {
        return ResponseEntity.ok(playerService.getPlayerDetails(id));
    }

    @Override
    public ResponseEntity<PlayerDto> blockPlayer(BlockPlayerRequest request) {
        PlayerDto blockedPlayerDto = playerService.blockPlayer(request.getPlayerToBlockId());
        return ResponseEntity.ok(blockedPlayerDto);
    }

    @Override
    public ResponseEntity<PlayerDto> unblockPlayer(UnblockPlayerRequest request) {
        PlayerDto blockedPlayerDto = playerService.unblockPlayer(request.getPlayerToUnblockId());
        return ResponseEntity.ok(blockedPlayerDto);
    }

    @Override
    public ResponseEntity<List<PlayerDto>> getBlockedPlayers() {
        List<PlayerDto> blockedPlayersDto = playerService.getBlockedPlayers();
        return ResponseEntity.ok(blockedPlayersDto);
    }

    @Override
    public ResponseEntity<Void> forgotPassword(ForgotPasswordRequest request) {
        playerService.forgotPassword(request.getUsernameOrEmail());
        return ResponseEntity.ok().build();
    }

    @Override
    public ResponseEntity<Void> resetPassword(ResetPasswordRequest request) {
        playerService.resetPassword(request.getToken(), request.getNewPassword());
        return ResponseEntity.ok().build();
    }

    @Override
    public ResponseEntity<Void> verifyEmail(VerifyEmailRequest request) {
        playerService.verifyEmail(request.getToken());
        return ResponseEntity.ok().build();
    }

    @Override
    public ResponseEntity<Void> updatePlayerInfo(UpdatePlayerInfoRequest request) {
        playerService.updatePlayerInfo(playerMapper.toParam(request));
        return ResponseEntity.ok().build();
    }
}
