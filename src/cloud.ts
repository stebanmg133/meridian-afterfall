import { initializeApp } from 'firebase/app';
import { firebaseIdentityForUsername } from './authIdentity';
import { isAccountPasswordLongEnough, MIN_ACCOUNT_PASSWORD_LENGTH } from './authPassword';
import {
  connectAuthEmulator,
  createUserWithEmailAndPassword,
  getAuth,
  onAuthStateChanged,
  signInWithEmailAndPassword,
  signOut,
  updateProfile,
  type User,
} from 'firebase/auth';
import {
  get,
  getDatabase,
  onDisconnect,
  onValue,
  ref,
  remove,
  set,
  update,
  type Database,
} from 'firebase/database';

const env = import.meta.env;
const config = {
  apiKey: env.VITE_FIREBASE_API_KEY,
  authDomain: env.VITE_FIREBASE_AUTH_DOMAIN,
  databaseURL: env.VITE_FIREBASE_DATABASE_URL,
  projectId: env.VITE_FIREBASE_PROJECT_ID,
  appId: env.VITE_FIREBASE_APP_ID,
};

export const cloudConfigured = Object.values(config).every(Boolean);
const firebaseApp = cloudConfigured ? initializeApp(config) : undefined;
export const auth = firebaseApp ? getAuth(firebaseApp) : undefined;
if (auth && env.DEV && env.VITE_FIREBASE_AUTH_EMULATOR_URL) connectAuthEmulator(auth, env.VITE_FIREBASE_AUTH_EMULATOR_URL, { disableWarnings: true });
const database: Database | undefined = firebaseApp ? getDatabase(firebaseApp) : undefined;

export type GameUser = { uid: string; name: string };
export type RoomPlayer = { name: string; online: boolean; x: number; y: number; z: number; rotationY: number; shotSeq: number; targetId?: string; targetPlayerId?: string; pickupId?: string; damage?: number; hp?: number; alive?: boolean; score?: number };
export type RoomState = { hostUid: string; status: 'lobby' | 'playing' | 'finished'; members: Record<string, RoomPlayer>; state?: { wave: number; kills: number; enemies: Record<string, { x: number; z: number; hp: number; alive: boolean }>; pickups?: Record<string, { weapon: 'rifle' | 'pistol' | 'shotgun' | 'precision' | 'smg' | 'burst' | 'carbine' | 'launcher' | 'marksman' | 'longshot' | 'lmg' | 'revolver'; x: number; z: number; map: 'lumen' | 'forest' | 'glacier' }>; gameMode?: 'coop' | 'forest'; map?: 'lumen' | 'forest' | 'glacier'; engine?: 'godot' } };

function requireAuth() {
  if (!auth) throw new Error('FIREBASE_NOT_CONFIGURED');
  return auth;
}

function requireDatabase() {
  if (!database) throw new Error('FIREBASE_NOT_CONFIGURED');
  return database;
}

export function watchUser(callback: (user: GameUser | null) => void) {
  if (!auth) return () => undefined;
  return onAuthStateChanged(auth, (user: User | null) => callback(user ? {
    uid: user.uid,
    name: user.displayName || 'Vanguardia',
  } : null));
}

export async function registerUser(username: string, password: string) {
  if (!isAccountPasswordLongEnough(password)) throw Object.assign(new Error('PASSWORD_TOO_SHORT'), { code: 'PASSWORD_TOO_SHORT' });
  const user = await createUserWithEmailAndPassword(requireAuth(), firebaseIdentityForUsername(username), password);
  await updateProfile(user.user, { displayName: username.trim() });
  return user.user;
}

export async function loginUser(username: string, password: string) {
  return signInWithEmailAndPassword(requireAuth(), firebaseIdentityForUsername(username), password);
}

export async function logoutUser() {
  await signOut(requireAuth());
}

function makeRoomCode() {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  const bytes = crypto.getRandomValues(new Uint8Array(8));
  return [...bytes].map((byte) => alphabet[byte % alphabet.length]).join('');
}

export async function createRoom(uid: string, name: string, gameMode: 'coop' | 'forest' = 'coop', map: 'lumen' | 'forest' | 'glacier' = 'lumen') {
  const db = requireDatabase();
  const code = makeRoomCode();
  await set(ref(db, `rooms/${code}/hostUid`), uid);
  await set(ref(db, `rooms/${code}/status`), 'lobby');
  await set(ref(db, `rooms/${code}/members/${uid}`), { name, online: true, x: 0, y: 1.72, z: -37, rotationY: 0, shotSeq: 0, hp: 100, alive: true, score: 0 } satisfies RoomPlayer);
  await set(ref(db, `rooms/${code}/state`), { wave: 1, kills: 0, enemies: {}, gameMode, map });
  await onDisconnect(ref(db, `rooms/${code}/members/${uid}/online`)).set(false);
  return code;
}

export async function joinRoom(codeValue: string, uid: string, name: string) {
  const db = requireDatabase();
  const code = codeValue.trim().toUpperCase();
  if (!/^[A-HJ-NP-Z2-9]{8}$/.test(code)) throw new Error('ROOM_CODE_INVALID');
  const roomRef = ref(db, `rooms/${code}`);
  const snapshot = await get(roomRef);
  const room = snapshot.val() as RoomState | null;
  if (!room) throw new Error('ROOM_NOT_FOUND');
  if (room.state?.engine === 'godot') throw new Error('ROOM_ENGINE_MISMATCH');
  if (room.status !== 'lobby') throw new Error('ROOM_ALREADY_STARTED');
  await update(ref(db, `rooms/${code}/members/${uid}`), {
    name,
    online: true,
    x: 0,
    y: 1.72,
    z: -37,
    rotationY: 0,
    shotSeq: 0,
    hp: 100,
    alive: true,
    score: 0,
  } satisfies RoomPlayer);
  await onDisconnect(ref(db, `rooms/${code}/members/${uid}/online`)).set(false);
  return code;
}

export function watchRoom(code: string, callback: (room: RoomState | null) => void) {
  return onValue(ref(requireDatabase(), `rooms/${code}`), (snapshot) => callback(snapshot.val() as RoomState | null), () => callback(null));
}

export function writeRoomPlayer(code: string, uid: string, player: Partial<RoomPlayer>) {
  return update(ref(requireDatabase(), `rooms/${code}/members/${uid}`), player);
}

export function writeRoomState(code: string, state: RoomState['state']) {
  return set(ref(requireDatabase(), `rooms/${code}/state`), state);
}

export function writeRoomStatus(code: string, status: RoomState['status']) {
  return set(ref(requireDatabase(), `rooms/${code}/status`), status);
}

export async function leaveRoom(code: string, uid: string) {
  const db = requireDatabase();
  const roomRef = ref(db, `rooms/${code}`);
  const snapshot = await get(roomRef);
  const room = snapshot.val() as RoomState | null;
  if (!room) return;
  await remove(ref(db, `rooms/${code}/members/${uid}`));
  const remaining = Object.keys(room.members ?? {}).filter((memberUid) => memberUid !== uid);
  if (remaining.length && room.hostUid === uid) await set(ref(db, `rooms/${code}/hostUid`), remaining[0]);
}

export function authErrorMessage(error: unknown) {
  const code = typeof error === 'object' && error && 'code' in error ? String(error.code) : String(error).replace(/^Error:\s*/, '');
  const messages: Record<string, string> = {
    'auth/email-already-in-use': 'Ese nombre de jugador ya tiene una cuenta.',
    'auth/invalid-email': 'El nombre de jugador no es válido.',
    'auth/weak-password': 'El servicio rechazó esa contraseña.',
    PASSWORD_TOO_SHORT: `Para una cuenta nueva, usa una contraseña de al menos ${MIN_ACCOUNT_PASSWORD_LENGTH} caracteres.`,
    'auth/invalid-credential': 'Nombre de jugador o contraseña incorrectos.',
    'auth/network-request-failed': 'No se pudo conectar. Revisa tu conexión.',
    'auth/too-many-requests': 'Hubo demasiados intentos; espera un momento.',
    'auth/operation-not-allowed': 'El administrador debe habilitar el acceso con contraseña en Firebase Auth.',
    'database/permission-denied': 'Firebase rechazó el acceso. Revisa las reglas de la base de datos.',
    FIREBASE_NOT_CONFIGURED: 'El administrador aún no ha conectado Firebase.',
    USERNAME_INVALID: 'Usa de 3 a 20 letras o números; puedes incluir punto, guion o guion bajo.',
    ROOM_CODE_INVALID: 'El código debe tener ocho letras o números.',
    ROOM_NOT_FOUND: 'No encontré una sala con ese código.',
    ROOM_ENGINE_MISMATCH: 'Esa sala es de Inkbound Frontier para Godot; usa su enlace para unirte.',
    ROOM_ALREADY_STARTED: 'La partida ya empezó; pide al anfitrión una sala nueva.',
  };
  return messages[code] ?? 'No se pudo completar. Revisa los datos e inténtalo otra vez.';
}
