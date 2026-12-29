package services

import (
	"malea_api/internal/adapter/in/dto"
	"malea_api/internal/application/utils"
	"malea_api/internal/domain/models"
)

type RegisterService struct{}

func Register(user dto.RegisterInputDto) (*models.User, error) {
	return utils.BuildUserFromInput(user)
}
