package out

type IPasswordHasher interface {
	Hash(password string) (string, error)
	Match(rawPassword string, hahPassword string) bool
}
