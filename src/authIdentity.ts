const diacritics = /[\u0300-\u036f]/g;
const usernamePattern = /^[a-z0-9][a-z0-9._-]{1,18}[a-z0-9]$/;

export function normalizePlayerUsername(value: string) {
  return value.trim().normalize('NFKD').replace(diacritics, '').toLowerCase();
}

export function firebaseIdentityForUsername(value: string) {
  const username = normalizePlayerUsername(value);
  if (!usernamePattern.test(username)) throw new Error('USERNAME_INVALID');
  return `${username}@players.meridian.invalid`;
}
