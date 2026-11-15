// ============================================================
// Backend sync — talks to the GateWall .NET API (hosted at
// gatewall.turtoo.app) so the "TOP RANKS" screen shows a real
// cross-device leaderboard instead of only runs played on this one phone.
//
// Every call here is fire-and-forget-safe: if the API is unreachable
// (offline, backend down, request times out) every function just
// resolves to `null` and the caller falls back to the on-device data.
// The game never blocks or breaks because of this.
// ============================================================

// The native app (real device or emulator) and any production web build
// call the real deployed API. Only an actual local-browser dev session
// (running off localhost/127.0.0.1, not wrapped in Capacitor) falls back
// to a local backend on :5041, so `dotnet run`-ing the API locally still
// works during development without touching this file.
export const API_BASE_URL = (() => {
  if (typeof window === 'undefined') return 'https://gatewall.turtoo.app';
  const isNative = window.location.origin.includes('caps://') || !!window.Capacitor?.isNativePlatform?.();
  const isLocalDevHost = !isNative && ['localhost', '127.0.0.1'].includes(window.location.hostname);
  return isLocalDevHost ? 'http://localhost:5041' : 'https://gatewall.turtoo.app';
})();

const TIMEOUT_MS = 6000;
const DEVICE_ID_KEY = 'crystalgate-device-id';

async function request(path, opts = {}) {
  if (typeof fetch !== 'function') return null; // very old WebView — treat as offline
  const ctrl = typeof AbortController !== 'undefined' ? new AbortController() : null;
  const timer = ctrl ? setTimeout(() => ctrl.abort(), TIMEOUT_MS) : null;
  try {
    const res = await fetch(`${API_BASE_URL}${path}`, {
      headers: { 'Content-Type': 'application/json' },
      signal: ctrl?.signal,
      ...opts,
    });
    if (!res.ok) return null;
    return await res.json();
  } catch {
    return null; // offline, DNS failure, backend not deployed, CORS, timeout — all treated the same
  } finally {
    if (timer) clearTimeout(timer);
  }
}

// A stable per-install id so the same phone always maps back to the
// same server-side Player row across app restarts.
export async function getDeviceId() {
  try {
    // 1. If running as a native Android/iOS app, use the actual hardware UUID
    if (window.Capacitor && window.Capacitor.Plugins && window.Capacitor.Plugins.Device) {
      const info = await window.Capacitor.Plugins.Device.getId();
      return info.identifier; // this persists across app uninstalls/reinstalls!
    }
  } catch (e) {
    console.warn("Capacitor Device plugin failed:", e);
  }

  // 2. Fallback to localStorage for browser/web builds
  try {
    let id = localStorage.getItem(DEVICE_ID_KEY);
    if (!id) {
      id = 'dev-' + Math.random().toString(36).slice(2) + Date.now().toString(36);
      localStorage.setItem(DEVICE_ID_KEY, id);
    }
    return id;
  } catch {
    return 'dev-anon'; // localStorage unavailable — degrade gracefully, no crash
  }
}

export const backend = {
  // Registers this device (idempotent — same DeviceId always returns the
  // same player). Returns { id, name, email, recoveryCode, coins, ... } or null.
  async register(name, email) {
    return request('/api/players/register', {
      method: 'POST',
      body: JSON.stringify({ deviceId: await getDeviceId(), name, email }),
    });
  },

  // Pushes local progress up so the leaderboard/admin panel stay current.
  async sync(playerId, patch) {
    if (!playerId) return null;
    return request(`/api/players/${playerId}/sync`, { method: 'PUT', body: JSON.stringify({ ...patch, deviceId: await getDeviceId() }) });
  },

  async getProfile(playerId) {
    if (!playerId) return null;
    return request(`/api/players/${playerId}`);
  },

  // Reclaims an existing account on a new device using its recovery code.
  async recover(recoveryCode) {
    return request('/api/players/recover', {
      method: 'POST',
      body: JSON.stringify({ recoveryCode, deviceId: await getDeviceId() }),
    });
  },

  async submitScore(playerId, score, stageReached) {
    if (!playerId) return null;
    return request('/api/scores', {
      method: 'POST',
      body: JSON.stringify({ playerId, deviceId: await getDeviceId(), score, stageReached }),
    });
  },

  // Global top-N across ALL players (not just this device).
  async topLeaderboard(count = 20) {
    return request(`/api/leaderboard/top?count=${count}`);
  },

  // Invite friends: { code, friends, unpaid, invited } or null when offline.
  async inviteInfo(playerId) {
    if (!playerId) return null;
    return request(`/api/invite/${playerId}`);
  },

  // Uses a friend's code. Returns { coins, inviterName } or { error } with
  // the server's reason ("That code doesn't work.").
  async claimInvite(playerId, code) {
    if (!playerId) return { error: 'Not connected yet — try again in a moment.' };
    try {
      const res = await fetch(`${API_BASE_URL}/api/invite/claim`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ playerId, deviceId: await getDeviceId(), code }),
      });
      if (res.ok) return await res.json();
      const text = (await res.text()).replace(/^"|"$/g, '');
      return { error: text || "That code doesn't work." };
    } catch {
      return { error: 'No connection — try again later.' };
    }
  },

  // Collects the reward for friends who joined with this player's code.
  async collectInvites(playerId) {
    if (!playerId) return null;
    return request('/api/invite/collect', { method: 'POST', body: JSON.stringify({ playerId, deviceId: await getDeviceId() }) });
  },
};
