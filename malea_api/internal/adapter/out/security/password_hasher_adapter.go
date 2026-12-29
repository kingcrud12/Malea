package security

import (
	"fmt"
	errormessages "malea_api/internal/domain/error_messages"

	"golang.org/x/crypto/bcrypt"
)

type PasswordHasherAdapter struct{}

func NewPasswordHasherAdapter() *PasswordHasherAdapter {
	return &PasswordHasherAdapter{}
}

func Hash(password string) (string, error) {
	passwordHashed, err := bcrypt.GenerateFromPassword([]byte(password), bcrypt.DefaultCost)

	if err != nil {
		return "", fmt.Errorf("%w : %s", errormessages.ErrHashingPassword, err)
	}

	return string(passwordHashed), nil
}

func Match(rawPassword string, hashedPassword string) bool {
	return bcrypt.CompareHashAndPassword([]byte(rawPassword), []byte(hashedPassword)) == nil
}
