package org.murlan.um.service.mapper;

import org.murlan.um.api.request.CreateRoomRequest;
import org.murlan.um.model.RoomEntity;
import org.murlan.um.model.RoomPlayerEntity;
import org.murlan.um.model.dto.PlayerScoreDto;
import org.murlan.um.model.dto.RoomItemDto;
import org.murlan.um.service.param.CreateRoomParam;
import org.springframework.stereotype.Component;

import java.util.Comparator;
import java.util.List;

@Component
public final class RoomMapper {

    public CreateRoomParam toParam(CreateRoomRequest request) {
        return new CreateRoomParam(
                request.getId(),
                request.getName(),
                request.getIsPublic(),
                request.getCreationDate(),
                request.getTotalScoreToWin(),
                request.getTurnDurationInSeconds(),
                request.getRoundsPlayed(),
                request.getTotalScores(),
                request.getOwnerId()
        );
    }

    public RoomItemDto toItemDto(RoomEntity entity, List<RoomPlayerEntity> roomPlayers) {
        return RoomItemDto.builder()
                .id(entity.getId().toString())
                .name(entity.getName())
                .creationDate(entity.getCreationDate())
                .finishedDate(entity.getFinishedDate())
                .totalScoreToWin(entity.getTotalScoreToWin())
                .turnDurationInSeconds(entity.getTurnDurationInSeconds())
                .roundsPlayed(entity.getRoundsPlayed())
                .playerScores(toPlayerScores(roomPlayers))
                .ownerId(entity.getOwner().getId())
                .build();
    }

    private List<PlayerScoreDto> toPlayerScores(List<RoomPlayerEntity> entities) {
        return entities.stream()
                .sorted(Comparator.comparingInt(RoomPlayerEntity::getPlacementIndex))
                .map(rp -> new PlayerScoreDto(
                        rp.getId().getPlayerId(),
                        rp.getPlayer().getUsername(),
                        rp.getPlayer().getProfileIcon().getId(),
                        rp.getTotalScore())
                )
                .toList();
    }
}
