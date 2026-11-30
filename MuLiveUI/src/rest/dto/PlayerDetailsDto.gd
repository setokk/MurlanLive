class_name PlayerDetailsDto
extends RefCounted

var id: int = -1
var username: String = ""
var creation_date: String = ""
var email: Variant = null
var profile_icon_id: int = 0
var rank: Variant = null
var rating: Variant = null
var total_rooms_played: int = 0
var total_wins: int = 0

static func from_dict(data: Dictionary) -> PlayerDetailsDto:
	var dto := PlayerDetailsDto.new()
	dto.id = int(data.get("id", -1))
	dto.username = data.get("username", "")
	dto.creation_date = data.get("creationDate", "")
	dto.email = data.get("email", null)
	dto.profile_icon_id = int(data.get("profileIconId", 0))
	dto.rank = data.get("rank", null)
	dto.rating = data.get("rating", null)
	dto.total_rooms_played = int(data.get("totalRoomsPlayed", 0))
	dto.total_wins = int(data.get("totalWins", 0))
	return dto

func to_dict() -> Dictionary:
	return {
		"id": id,
		"username": username,
		"creationDate": creation_date,
		"email": email,
		"profileIconId": profile_icon_id,
		"rank": rank,
		"rating": rating,
		"totalRoomsPlayed": total_rooms_played,
		"totalWins": total_wins,
	}
