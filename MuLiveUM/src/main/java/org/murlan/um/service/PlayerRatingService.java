package org.murlan.um.service;

import lombok.RequiredArgsConstructor;
import org.murlan.um.core.ranking.Rank;
import org.murlan.um.core.ranking.RankingSystem;
import org.murlan.um.core.ranking.Rating;
import org.murlan.um.model.PlayerRatingEntity;
import org.murlan.um.model.dto.RankRatingDto;
import org.murlan.um.repository.PlayerRatingRepository;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class PlayerRatingService {
    private final PlayerRatingRepository ratingRepository;

    public Map<Long, RankRatingDto> updatePlayerRatings(
            Map<Long, Short> pointsByPlayerId,
            int totalScoreToWin
    ) {
        List<Long> ids = pointsByPlayerId.keySet().stream().sorted().toList();

        Map<Long, PlayerRatingEntity> entities = ratingRepository.findAllForUpdate(ids).stream()
                .collect(Collectors.toMap(
                        PlayerRatingEntity::getPlayerId,
                        Function.identity()
                ));

        List<Rating> ratings = new ArrayList<>(ids.size());
        List<Rating> previousRatings = new ArrayList<>(ids.size());
        double[] points = new double[ids.size()];

        for (int i = 0; i < ids.size(); i++) {
            Long id = ids.get(i);
            PlayerRatingEntity entity = entities.get(id);
            // Missing ratings default to new Rating() (MU0/SIGMA0/0) — identical numbers
            // to the entity defaults previously built via PlayerRatingEntity.newFor(...).
            Rating rating = entity != null ? entity.toRating() : new Rating();

            previousRatings.add(rating.copy());
            ratings.add(rating);
            points[i] = pointsByPlayerId.get(id);
        }

        int[] ranks = RankingSystem.ranksFromPoints(points, true);
        RankingSystem.updateMatch(ratings, ranks, totalScoreToWin);

        Map<Long, RankRatingDto> result = new HashMap<>();
        List<String> playerIds = new ArrayList<>(ids.size());
        List<String> mus = new ArrayList<>(ids.size());
        List<String> sigmas = new ArrayList<>(ids.size());
        List<String> roomsPlayed = new ArrayList<>(ids.size());

        for (int i = 0; i < ids.size(); i++) {
            Long playerId = ids.get(i);

            Rating previous = previousRatings.get(i);
            Rating current = ratings.get(i);

            playerIds.add(playerId.toString());
            mus.add(Double.toString(current.mu));
            sigmas.add(Double.toString(current.sigma));
            roomsPlayed.add(Integer.toString(current.roomsPlayed));

            result.put(playerId, RankRatingDto.builder()
                    .previousRank((short) Rank.of(previous).ordinal())
                    .newRank((short) Rank.of(current).ordinal())
                    .previousRating(previous.displayRating())
                    .newRating(current.displayRating())
                    .build());
        }

        // Single round trip: inserts new rows (ON CONFLICT DO UPDATE handles existing ones).
        ratingRepository.updateRatings(
                String.join(",", playerIds),
                String.join(",", mus),
                String.join(",", sigmas),
                String.join(",", roomsPlayed));

        return result;
    }
}
