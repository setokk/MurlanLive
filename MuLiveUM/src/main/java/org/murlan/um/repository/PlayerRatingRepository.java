package org.murlan.um.repository;

import jakarta.persistence.LockModeType;
import org.murlan.um.model.PlayerRatingEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Collection;
import java.util.List;

public interface PlayerRatingRepository extends JpaRepository<PlayerRatingEntity, Long> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT r FROM PlayerRatingEntity r WHERE r.playerId IN :ids ORDER BY r.playerId")
    List<PlayerRatingEntity> findAllForUpdate(@Param("ids") Collection<Long> ids);

    @Modifying
    @Query(nativeQuery = true, value = """
        INSERT INTO player_rating (player_id, mu, sigma, rooms_played)
        SELECT player_id, mu, sigma, rooms_played
        FROM unnest(string_to_array(:playerIds, ',')::bigint[],
                    string_to_array(:mus, ',')::double precision[],
                    string_to_array(:sigmas, ',')::double precision[],
                    string_to_array(:roomsPlayed, ',')::int[])
             AS t(player_id, mu, sigma, rooms_played)
        ON CONFLICT (player_id) DO UPDATE
        SET mu = EXCLUDED.mu,
            sigma = EXCLUDED.sigma,
            rooms_played = EXCLUDED.rooms_played,
            version = player_rating.version + 1
    """)
    void updateRatings(@Param("playerIds") String playerIds,
                       @Param("mus") String mus,
                       @Param("sigmas") String sigmas,
                       @Param("roomsPlayed") String roomsPlayed);
}
