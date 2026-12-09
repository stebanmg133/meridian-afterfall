import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';
import { firebaseIdentityForUsername } from '../src/authIdentity.ts';
import { isAccountPasswordLongEnough, MIN_ACCOUNT_PASSWORD_LENGTH } from '../src/authPassword.ts';

test('maps player usernames consistently to a private Firebase identity', () => {
  assert.equal(firebaseIdentityForUsername('Ángel_09'), 'angel_09@players.meridian.invalid');
  assert.equal(firebaseIdentityForUsername('Vanguardia09'), firebaseIdentityForUsername('vanguardia09'));
});

test('rejects usernames outside the displayed 3–20 character format', () => {
  for (const username of ['ab', 'player name', 'player/name', '.player', 'player-']) {
    assert.throws(() => firebaseIdentityForUsername(username), { message: 'USERNAME_INVALID' });
  }
});

test('the account screen asks for a player name and has no email field', async () => {
  const html = await readFile(new URL('../index.html', import.meta.url), 'utf8');
  assert.match(html, /id="auth-username"/);
  assert.doesNotMatch(html, /id="auth-email"|type="email"/);
  assert.match(html, new RegExp(`id="auth-password"[^>]*minlength="${MIN_ACCOUNT_PASSWORD_LENGTH}"`));
});

test('new account passwords require six characters', () => {
  assert.equal(MIN_ACCOUNT_PASSWORD_LENGTH, 6);
  assert.equal(isAccountPasswordLongEnough('abcde'), false);
  assert.equal(isAccountPasswordLongEnough('abcdef'), true);
});
