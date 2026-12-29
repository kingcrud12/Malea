package utils

import (
	"malea_api/internal/adapter/in/dto"
	"malea_api/internal/domain/models"
)

func BuildUserFromInput(user dto.RegisterInputDto, passwordHashed string) (*models.User, error) {
	return models.NewUser(
		user.Pseudo,
		user.Email,
		passwordHashed,
	)
}
