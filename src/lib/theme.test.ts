import test from 'node:test';
import assert from 'node:assert/strict';
import {
  computeLiveApproachMetrics,
  cycleThemePreference,
  estimateKarachiEtaMinutes,
  resolveThemeMode,
} from './theme';

test('resolveThemeMode honors manual daylight and obsidian overrides', () => {
  assert.equal(resolveThemeMode('daylight', { hour: 23, systemPrefersDark: true }), 'daylight');
  assert.equal(resolveThemeMode('obsidian', { hour: 12, systemPrefersDark: false }), 'obsidian');
});

test('resolveThemeMode handles auto mode for Karachi daytime vs nighttime and OS dark preference', () => {
  assert.equal(resolveThemeMode('auto', { hour: 11, systemPrefersDark: false }), 'daylight');
  assert.equal(resolveThemeMode('auto', { hour: 21, systemPrefersDark: false }), 'obsidian');
  assert.equal(resolveThemeMode('auto', { hour: 13, systemPrefersDark: true }), 'obsidian');
});

test('cycleThemePreference cycles cleanly between daylight, obsidian, and auto', () => {
  assert.equal(cycleThemePreference('daylight'), 'obsidian');
  assert.equal(cycleThemePreference('obsidian'), 'auto');
  assert.equal(cycleThemePreference('auto'), 'daylight');
});

test('computeLiveApproachMetrics scales remaining km and ETA smoothly down to arrival', () => {
  const mid = computeLiveApproachMetrics(2.4, 16, 50);
  assert.equal(mid.remainingKm, 1.2);
  assert.equal(mid.remainingEtaMinutes, 8);
  assert.equal(mid.arrived, false);

  const arrived = computeLiveApproachMetrics(2.4, 16, 100);
  assert.equal(arrived.remainingKm, 0);
  assert.equal(arrived.remainingEtaMinutes, 0);
  assert.equal(arrived.arrived, true);
});

test('estimateKarachiEtaMinutes returns realistic bounded motorbike arrival minutes', () => {
  assert.equal(estimateKarachiEtaMinutes(0.8), 7);
  assert.equal(estimateKarachiEtaMinutes(3.5), 17);
  assert.equal(estimateKarachiEtaMinutes(20), 45);
});
