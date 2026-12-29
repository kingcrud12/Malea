package models

import (
	"fmt"
	errormessages "malea_api/internal/domain/error_messages"
	"malea_api/internal/domain/validators"
	"time"
	"uuid"
)

type User struct {
	Id          string
	FirstName   string
	LastName    string
	Email       string
	Password    string
	Pseudo      string
	PhotoUrl    string
	PhoneNumber string
	Gender      string
	Age         string
	CreatedAt   time.Time
	UpdatedAt   time.Time
}

func NewUser(pseudo string, email string, password string) (*User, error) {
	if !validators.IsEmailValid(email) {
		return nil, fmt.Errorf("%w : %s", errormessages.ErrInvalidEmail, email)
	}
	return &User{
		Id:       uuid.New().String(),
		Pseudo:   pseudo,
		Email:    email,
		Password: password,
	}, nil
}
