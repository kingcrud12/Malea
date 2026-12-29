package tests

import (
	"malea_api/internal/adapter/out/security"
	"testing"

	"github.com/stretchr/testify/assert"
)

type User1 struct {
	password string
}

var yann = User1{password: "Dodok12@"}

var hashed, err = security.Hash(yann.password)

func TestCompareHashSucceed(t *testing.T) {
	assert.NoError(t, err)
	assert.True(t, security.Match(hashed, yann.password))
}

func TestCompareHashfailed(t *testing.T) {
	assert.False(t, security.Match(hashed, "mauvais-mot-de-passe"))
}
