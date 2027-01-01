import { type ReactNode, useEffect, useState } from "react";

type Result = {
  watchApp?: "music" | "player";
  options?: { ip: string; name: string }[];
  ip?: string;
  seconds?: number;
  code?: string;
  count?: number;
  preparing?: string;
  summary?: string;
  transfers?: number;
  permission?: boolean;
  error?: string;
};

function read(action = "status", ip = ""): Result {
  try {
    const probe = window.LooptoneAndroid;
    if (!probe?.probe) return { error: "Open RUNXERA Music on Android to sync." };
    return JSON.parse(probe.probe(action, ip));
  } catch {
    return { error: "Unable to check the phone network." };
  }
}

export function SmartSync({
  children,
  tracks,
  playlists,
}: {
  children: ReactNode;
  tracks: { id: string; title: string; artist: string; album: string }[];
  playlists: { name: string; ids: readonly string[] }[];
}) {
  const [state, setState] = useState<Result>(() => read());
  const [watchApp, setWatchApp] = useState(state.watchApp ?? "music");
  const [ip, setIp] = useState("");
  const active = state.ip;
  const polling = Boolean(active || state.preparing);
  useEffect(() => {
    if (!polling) {
      const refresh = () => setState(read());
      window.addEventListener("focus", refresh);
      return () => window.removeEventListener("focus", refresh);
    }
    const timer = window.setInterval(() => setState(read()), 2000);
    return () => window.clearInterval(timer);
  }, [polling]);
  useEffect(
    () => () => {
      read("stop");
    },
    [],
  );
  const list = state.options ?? [];
  const chosen = list.find((o) => o.ip === ip)?.ip ?? list[0]?.ip ?? "";
  const provider = state.watchApp === "player" ? "RUNXERA Player" : "RUNXERA Music";
  const seconds = state.seconds ?? 0;
  return (
    <div className="garmin-sync">
      {polling ? (
        <section className="sync-card">
          {state.preparing ? (
            <p role="status">{state.preparing}</p>
          ) : (
            <>
              <h3 className="sound-label">{provider}</h3>
              <p>
                Open <strong>Sync playlist</strong> on your watch. Enter the IP and PIN below.
              </p>
              <dl className="sync-credentials">
                <div>
                  <dt>Phone IP</dt>
                  <dd>{active}</dd>
                </div>
                <div>
                  <dt>PIN</dt>
                  <dd>{state.code}</dd>
                </div>
              </dl>
              <p role="status">{state.summary}</p>
              <p>
                {state.transfers ?? 0} transfers · Idle timeout {Math.floor(seconds / 60)}:
                {String(seconds % 60).padStart(2, "0")}
              </p>
            </>
          )}
          <p>Keep this screen open until sync finishes.</p>
          <button type="button" className="sync-primary" onClick={() => setState(read("stop"))}>
            {state.preparing ? "Cancel" : "Stop sharing"}
          </button>
        </section>
      ) : (
        <>
          {children}
          <section className="sync-card">
            <label htmlFor="sync-watch-app">App on your watch</label>
            <select
              id="sync-watch-app"
              value={watchApp}
              onChange={(e) => setWatchApp(e.target.value === "player" ? "player" : "music")}
            >
              <option value="music">RUNXERA Music · 6-digit PIN</option>
              <option value="player">RUNXERA Player · 4-digit PIN</option>
            </select>
            {watchApp === "player" && <p>Stop any active share in RUNXERA Sync first.</p>}
            <p>Connect both devices to the same Wi-Fi or your phone’s 2.4 GHz hotspot.</p>
            {state.permission ? (
              <button type="button" onClick={() => setState(read("permission"))}>
                Allow local network
              </button>
            ) : (
              <div className="sync-address">
                {list.length > 1 ? (
                  <select
                    aria-label="Phone IP"
                    value={chosen}
                    onChange={(e) => setIp(e.target.value)}
                  >
                    {list.map((o) => (
                      <option key={o.ip} value={o.ip}>
                        {o.ip} · {o.name}
                      </option>
                    ))}
                  </select>
                ) : (
                  <span>
                    Phone IP <strong>{chosen || "Unavailable"}</strong>
                  </span>
                )}
                <button type="button" onClick={() => setState(read())}>
                  Refresh
                </button>
              </div>
            )}
            {state.error && <p role="alert">{state.error}</p>}
            <div className="sync-actions">
              <span aria-live="polite">
                {playlists.length} / 20 playlists
                <br />
                {tracks.length} / 500 songs
              </span>
              <button
                className="sync-primary"
                type="button"
                disabled={!chosen || !tracks.length || !!state.permission}
                onClick={() =>
                  setState(read(`share:${JSON.stringify({ tracks, playlists, watchApp })}`, chosen))
                }
              >
                Share playlist
              </button>
            </div>
            <p className="sync-note">Use a trusted network. Transfers are unencrypted.</p>
          </section>
          <details>
            <summary>Control music on your phone</summary>
            <p>
              Play a song on your phone, then open Music Controls on your paired watch. No watch app
              or PIN needed.
            </p>
          </details>
        </>
      )}
    </div>
  );
}
