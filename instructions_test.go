package main

import (
	"testing"

	"github.com/stretchr/testify/assert"
)

func TestCreateTaskInstructionsEscapesInput(t *testing.T) {
	got := createTaskInstructions("<script>")
	assert.Contains(t, got, "&lt;script&gt;")
	assert.Contains(t, got, "gemini_ask")
}
