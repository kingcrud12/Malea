package out

type PasswordHasher interface {
	Hash(password string) (string, error)
	Match(rawPassword string, hahPassword string) bool
}
