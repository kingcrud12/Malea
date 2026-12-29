package tests

import (
	"malea_api/internal/domain/validators"
	"testing"

	"github.com/stretchr/testify/assert"
)

var InvalidEmail = "dodoks"

func TestEmailInvalid(t *testing.T) {
	is_email_valid := validators.IsEmailValid(InvalidEmail)

	assert.False(t, is_email_valid)
}
