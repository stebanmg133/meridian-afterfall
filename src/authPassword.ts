export const MIN_ACCOUNT_PASSWORD_LENGTH = 6;

export function isAccountPasswordLongEnough(password: string) {
  return password.length >= MIN_ACCOUNT_PASSWORD_LENGTH;
}
