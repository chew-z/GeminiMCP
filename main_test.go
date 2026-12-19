package main

import (
	"testing"

	"github.com/stretchr/testify/assert"
)

func TestApplyCLIOverrides(t *testing.T) {
	cfg := &Config{GeminiTemperature: 1}
	require := applyCLIOverrides(&cliFlags{geminiTemperature: 0.4}, cfg, NewLogger(LevelError))
	assert.NoError(t, require)
	assert.Equal(t, 0.4, cfg.GeminiTemperature)
}
