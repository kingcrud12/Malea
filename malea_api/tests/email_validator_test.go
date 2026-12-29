package tests

import (
	"malea_api/internal/domain/validators"
	"testing"

	"github.com/stretchr/testify/assert"
)

var ValidEmail = "dodoks@gmail.com"

var InvalidEmail = "dodoks"

func TestEmailValid(t *testing.T) {
	assert.True(t, validators.IsEmailValid(ValidEmail))
}

func TestEmailInvalid(t *testing.T) {
	assert.False(t, validators.IsEmailValid(InvalidEmail))
}
