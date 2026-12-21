'use strict';

/**
 * Pure logic for the answerQuestion callable. No Firebase, no network:
 * everything here is unit-tested with `node --test`. index.js only wires
 * auth, App Check and the secret.
 */

/** Longest question text the function accepts. */
const MAX_TEXT_LENGTH = 8000;

/**
 * Validates the `text` field sent by the app.
 * @param {unknown} text
 * @returns {{ok: true, text: string} | {ok: false, code: string, message: string}}
 */
function validateQuestionText(text) {
  if (typeof text !== 'string') {
    return { ok: false, code: 'invalid-argument', message: 'text must be a string.' };
  }
  const trimmed = text.trim();
  if (trimmed.length === 0) {
    return { ok: false, code: 'invalid-argument', message: 'text is empty.' };
  }
  if (trimmed.length > MAX_TEXT_LENGTH) {
    return {
      ok: false,
      code: 'invalid-argument',
      message: `text is longer than ${MAX_TEXT_LENGTH} characters.`,
    };
  }
  return { ok: true, text: trimmed };
}

module.exports = { MAX_TEXT_LENGTH, validateQuestionText };
