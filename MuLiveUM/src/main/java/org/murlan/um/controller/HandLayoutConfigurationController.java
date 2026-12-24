package org.murlan.um.controller;

import lombok.RequiredArgsConstructor;
import org.murlan.um.api.request.CheckHandLayoutConfigurationRequest;
import org.murlan.um.api.request.UpdateHandLayoutConfigurationRequest;
import org.murlan.um.controller.api.HandLayoutConfigurationApi;
import org.murlan.um.error.BusinessLogicException;
import org.murlan.um.model.dto.HandLayoutDto;
import org.murlan.um.service.HandLayoutConfigurationService;
import org.murlan.um.service.mapper.HandLayoutConfigurationMapper;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.RestController;

import java.security.NoSuchAlgorithmException;
import java.util.List;
import java.util.Optional;

@RestController
@RequiredArgsConstructor
public class HandLayoutConfigurationController implements HandLayoutConfigurationApi {
    private final HandLayoutConfigurationService handLayoutConfigurationService;
    private final HandLayoutConfigurationMapper handLayoutConfigurationMapper;

    @Override
    public ResponseEntity<Void> updateHandLayoutConfiguration(List<HandLayoutDto> handLayouts) {
        UpdateHandLayoutConfigurationRequest request = new UpdateHandLayoutConfigurationRequest(handLayouts);
        request.validate();

        try {
            handLayoutConfigurationService.update(handLayoutConfigurationMapper.toParam(request));
        } catch (NoSuchAlgorithmException e) {
            throw new BusinessLogicException(HttpStatus.INTERNAL_SERVER_ERROR, "Failed to save hand layout configuration: " + e.getMessage());
        }

        return ResponseEntity.ok().build();
    }

    @Override
    public ResponseEntity<List<HandLayoutDto>> checkHandLayoutConfiguration(CheckHandLayoutConfigurationRequest request) {
        Optional<List<HandLayoutDto>> handLayouts = handLayoutConfigurationService.check(request.getSha());
        return handLayouts.map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.noContent().build());
    }
}
