package org.murlan.um.repository;

import org.murlan.um.model.RoomEntity;
import org.murlan.um.model.RoomPlayerEntity;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.Collection;
import java.util.List;
import java.util.UUID;

public interface RoomRepository extends JpaRepository<RoomEntity, UUID> {
    @Query("""
        SELECT DISTINCT r
        FROM RoomEntity r
        JOIN r.roomPlayers rp
        JOIN FETCH r.owner
        WHERE rp.player.id = :playerId
    """)
    List<RoomEntity> findAllRoomsByPlayerId(@Param("playerId") Long playerId, Pageable pageable);

    @Query("""
        SELECT DISTINCT r
        FROM RoomEntity r
        JOIN r.roomPlayers rp
        JOIN FETCH r.owner
        WHERE r.isPublic = true AND rp.player.id = :playerId
    """)
    List<RoomEntity> findPublicRoomsByPlayerId(@Param("playerId") Long playerId, Pageable pageable);

    @Query("""
        SELECT rp FROM RoomPlayerEntity rp
        JOIN FETCH rp.player p
        JOIN FETCH p.profileIcon
        WHERE rp.id.roomId IN :roomIds
        ORDER BY rp.placementIndex
    """)
    List<RoomPlayerEntity> findAllRoomPlayersByRoomIds(@Param("roomIds") Collection<UUID> roomIds);

    @Modifying
    @Query(nativeQuery = true, value = """
        WITH ins_room AS (
            INSERT INTO room (id, name, is_public, total_score_to_win, turn_duration_in_seconds,
                              rounds_played, creation_date, finished_date, owner_player_id)
            VALUES (:id, :name, :isPublic, :totalScoreToWin, :turnDurationInSeconds,
                    :roundsPlayed, :creationDate, :finishedDate, :ownerId)
        )
        INSERT INTO room_player (room_id, player_id, placement_index, total_score)
        SELECT :id, player_id, placement_index, total_score
        FROM unnest(string_to_array(:playerIds, ',')::bigint[],
                    string_to_array(:placements, ',')::smallint[],
                    string_to_array(:scores, ',')::smallint[])
             AS t(player_id, placement_index, total_score)
    """)
    void saveWithPlayers(@Param("id") UUID id,
                         @Param("name") String name,
                         @Param("isPublic") boolean isPublic,
                         @Param("totalScoreToWin") short totalScoreToWin,
                         @Param("turnDurationInSeconds") short turnDurationInSeconds,
                         @Param("roundsPlayed") short roundsPlayed,
                         @Param("creationDate") LocalDateTime creationDate,
                         @Param("finishedDate") LocalDateTime finishedDate,
                         @Param("ownerId") long ownerId,
                         @Param("playerIds") String playerIds,
                         @Param("placements") String placements,
                         @Param("scores") String scores);
}