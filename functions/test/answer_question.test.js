'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { MAX_TEXT_LENGTH, validateQuestionText } = require('../answer_question');

test('accepts and trims normal text', () => {
  assert.deepEqual(validateQuestionText('  What is 2+2?  '), { ok: true, text: 'What is 2+2?' });
});

test('rejects non-string and empty text', () => {
  assert.equal(validateQuestionText(undefined).ok, false);
  assert.equal(validateQuestionText(42).ok, false);
  assert.equal(validateQuestionText('   ').ok, false);
});

test('accepts exactly the limit and rejects one over', () => {
  assert.equal(validateQuestionText('a'.repeat(MAX_TEXT_LENGTH)).ok, true);
  const over = validateQuestionText('a'.repeat(MAX_TEXT_LENGTH + 1));
  assert.equal(over.ok, false);
  assert.equal(over.code, 'invalid-argument');
});
