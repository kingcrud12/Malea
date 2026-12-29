package validators

import "regexp"

var EmailRegexFormat = regexp.MustCompile(`[a-zA-Z0-9._%+-]+@[a-zA-Z]+\.{2,}`)

func IsEmailValid(email string) bool {
	return EmailRegexFormat.MatchString(email)
}
