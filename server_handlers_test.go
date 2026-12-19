package main

import (
	"testing"

	"github.com/stretchr/testify/assert"
)

func TestDegradedToolClearsExecution(t *testing.T) {
	assert.Nil(t, degradedTool(GeminiAskTool).Execution)
}
