package org.murlan.um.controller;

import lombok.RequiredArgsConstructor;
import org.murlan.um.api.request.CreateRoomRequest;
import org.murlan.um.controller.api.RoomsApi;
import org.murlan.um.error.BusinessLogicException;
import org.murlan.um.model.dto.RoomDto;
import org.murlan.um.model.dto.RoomItemDto;
import org.murlan.um.service.RoomService;
import org.murlan.um.service.mapper.RoomMapper;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequiredArgsConstructor
public class RoomController implements RoomsApi {
    private final RoomService roomService;
    private final RoomMapper roomMapper;

    @Override
    public ResponseEntity<RoomDto> createRoom(CreateRoomRequest request) {
        RoomDto room = roomService.createRoom(roomMapper.toParam(request));
        return ResponseEntity.ok(room);
    }

    @Override
    public ResponseEntity<List<RoomItemDto>> getRooms(Integer pageNumber, Long playerId) {
        if (pageNumber < 0) {
            throw new BusinessLogicException(HttpStatus.BAD_REQUEST, "pageNumber query parameter cannot be < 0");
        }
        if (playerId < 0) {
            throw new BusinessLogicException(HttpStatus.BAD_REQUEST, "playerId query parameter cannot be < 0");
        }
        List<RoomItemDto> rooms = roomService.getRooms(pageNumber, playerId);
        return ResponseEntity.ok(rooms);
    }
}
