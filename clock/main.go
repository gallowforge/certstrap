// Prints the time a Go program sees, to show that the runner clock was moved.
package main

import (
	"fmt"
	"time"
)

func main() {
	fmt.Println("time.Now() in a Go program:", time.Now().UTC().Format("2006-01-02 15:04:05 UTC"))
}
