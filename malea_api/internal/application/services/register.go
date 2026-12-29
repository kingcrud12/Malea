package services

import (
	"fmt"
	"malea_api/internal/adapter/in/dto"
	"malea_api/internal/application/ports/out"
	"malea_api/internal/application/utils"
	"malea_api/internal/domain/models"
)

type RegisterService struct {
	PasswordHasher out.IPasswordHasher
}

func NewRegisterService(passwordHasher out.IPasswordHasher) *RegisterService {
	return &RegisterService{PasswordHasher: passwordHasher}
}

func (s *RegisterService) Register(user dto.RegisterInputDto) (*models.User, error) {
	passwordHashed, err := s.PasswordHasher.Hash(user.Password)

	if err != nil {
		return nil, fmt.Errorf("Error during password hashing: %s", err)
	}

	return utils.BuildUserFromInput(user, passwordHashed)
}
