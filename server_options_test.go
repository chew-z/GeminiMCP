package main

import (
	"testing"

	"github.com/stretchr/testify/assert"
)

func TestBuildMCPServerOptions(t *testing.T) {
	assert.NotEmpty(t, buildMCPServerOptions(&Config{}, NewLogger(LevelError)))
}
