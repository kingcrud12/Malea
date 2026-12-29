package in

import (
	"malea_api/internal/adapter/in/dto"
	"malea_api/internal/domain/models"
)

type IRegister interface {
	register(user dto.RegisterInputDto) (*models.User, error)
}
