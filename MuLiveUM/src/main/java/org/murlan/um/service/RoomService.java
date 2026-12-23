package org.murlan.um.service;

import lombok.RequiredArgsConstructor;
import org.murlan.um.model.RoomEntity;
import org.murlan.um.model.RoomPlayerEntity;
import org.murlan.um.model.dto.RankRatingDto;
import org.murlan.um.model.dto.RoomDto;
import org.murlan.um.model.dto.RoomItemDto;
import org.murlan.um.repository.RoomRepository;
import org.murlan.um.service.mapper.RoomMapper;
import org.murlan.um.service.param.CreateRoomParam;
import org.murlan.um.util.DateUtils;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class RoomService {
    private final RoomRepository roomRepository;
    private final RoomMapper roomMapper;
    private final AuthService authService;
    private final PlayerRatingService playerRatingService;

    @Value("${mulive.pagination.size}")
    private int pageSize;

    @Transactional
    public RoomDto createRoom(CreateRoomParam param) {
        LocalDateTime finishedDate = DateUtils.getLocalDateTimeNowUTC();
        Map<Long, Short> scores = param.totalScores();

        List<String> playerIds = new ArrayList<>(scores.size());
        List<String> placements = new ArrayList<>(scores.size());
        List<String> scoreValues = new ArrayList<>(scores.size());

        short placement = 1;
        for (Map.Entry<Long, Short> entry : scores.entrySet()) {
            playerIds.add(entry.getKey().toString());
            placements.add(Short.toString(placement++));
            scoreValues.add(entry.getValue().toString());
        }

        roomRepository.saveWithPlayers(
                UUID.fromString(param.id()), param.name(), param.isPublic(),
                param.totalScoreToWin(), param.turnDurationInSeconds(), param.roundsPlayed(),
                param.creationDate(), finishedDate, param.ownerId(),
                String.join(",", playerIds), String.join(",", placements),
                String.join(",", scoreValues)
        );

        // Winner's actual final score (first entry; game server sends scores sorted desc),
        // not param.totalScoreToWin() — a match can end below the target (round limit, etc.).
        Short winnerScore = scores.values().iterator().next();
        Map<Long, RankRatingDto> playerRankings = param.isPublic()
                ? playerRatingService.updatePlayerRatings(scores, winnerScore)
                : null;

        return RoomDto.builder()
                .id(param.id())
                .name(param.name())
                .creationDate(param.creationDate())
                .finishedDate(finishedDate)
                .rankRatingsByPlayerId(playerRankings)
                .build();
    }

    public List<RoomItemDto> getRooms(int pageNumber, long playerId) {
        Pageable pageable = PageRequest.of(
                pageNumber, pageSize,
                Sort.by("creationDate").descending()
        );

        List<RoomEntity> rooms = authService.getAuthenticatedUser().getId().equals(playerId)
                ? roomRepository.findAllRoomsByPlayerId(playerId, pageable)
                : roomRepository.findPublicRoomsByPlayerId(playerId, pageable);

        List<UUID> roomIds = rooms.stream().map(RoomEntity::getId).toList();

        Map<UUID, List<RoomPlayerEntity>> playersByRoomId = roomRepository.findAllRoomPlayersByRoomIds(roomIds).stream()
                .collect(Collectors.groupingBy(rp -> rp.getId().getRoomId()));

        return rooms.stream()
                .map(room -> roomMapper.toItemDto(room, playersByRoomId.get(room.getId())))
                .toList();
    }
}
