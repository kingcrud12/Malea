package out

type IPasswordHasher interface {
	Hash(password string) (string, error)
	Match(hashedPassword string, rawPassword string) bool
}
