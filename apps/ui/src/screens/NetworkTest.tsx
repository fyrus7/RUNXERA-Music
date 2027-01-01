import { useEffect, useState } from "react";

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
  tracks,
  playlists,
}: {
  tracks: { id: string; title: string; artist: string; album: string }[];
  playlists: { name: string; ids: readonly string[] }[];
}) {
  const [state, setState] = useState<Result>(() => read());
  const [watchApp, setWatchApp] = useState(state.watchApp ?? "music");
  const [mode, setMode] = useState("Wi-Fi");
  const [ip, setIp] = useState("");
  const active = state.ip;
  const polling = Boolean(active || state.preparing);
  useEffect(() => {
    if (!polling) return;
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
  const chosen = list.some((o) => o.ip === ip) ? ip : list.length === 1 ? list[0]?.ip : "";
  return (
    <section className="sound-section rx-test">
      <h3 className="sound-label">Smart Sync</h3>
      {state.preparing ? (
        <>
          <p className="hint" role="status">
            {state.preparing}
          </p>
          <p className="hint">Keep this screen open. The PIN appears when the files are ready.</p>
          <button type="button" className="rx-start" onClick={() => setState(read("stop"))}>
            Cancel preparation
          </button>
        </>
      ) : active ? (
        <>
          <p className="hint">
            On your watch, open {state.watchApp === "player" ? "RUNXERA Player" : "RUNXERA Music"} →
            Sync playlist. Enter the phone address and PIN. Keep this screen open until the watch
            confirms the sync.
          </p>
          {state.summary && <p className="hint">{state.summary}</p>}
          <strong className="rx-ip">{active}</strong>
          <div className="rx-score">
            <span>
              PIN <b>{state.code}</b>
            </span>
            <span>
              Idle timeout {Math.floor((state.seconds ?? 0) / 60)}:
              {String((state.seconds ?? 0) % 60).padStart(2, "0")}
            </span>
          </div>
          <p className="hint" role="status">
            {state.count} selected · {state.transfers ?? 0} transfers
          </p>
          <button type="button" className="rx-start" onClick={() => setState(read("stop"))}>
            Stop sharing
          </button>
        </>
      ) : (
        <>
          <label className="hint" htmlFor="sync-watch-app">
            App on your watch
          </label>
          <select
            id="sync-watch-app"
            value={watchApp}
            onChange={(e) => setWatchApp(e.target.value === "player" ? "player" : "music")}
          >
            <option value="music">RUNXERA Music · 6-digit PIN</option>
            <option value="player">RUNXERA Player (Connect IQ) · 4-digit PIN</option>
          </select>
          {watchApp === "player" && (
            <p className="hint">
              Stop sharing in RUNXERA Sync first. A successful sync replaces the selected playlists
              on your watch.
            </p>
          )}
          <div className="rx-modes">
            {["Wi-Fi", "Hotspot"].map((m) => (
              <button
                key={m}
                type="button"
                aria-pressed={mode === m}
                onClick={() => {
                  setMode(m);
                  setIp("");
                  setState(read());
                }}
              >
                {m}
              </button>
            ))}
          </div>
          <p className="hint">
            {mode === "Wi-Fi"
              ? "Connect both devices to the same home network. Choose the phone’s Wi-Fi address."
              : "Turn on this phone’s 2.4 GHz hotspot first. Save it as a Wi-Fi network on your watch. Choose the hotspot address."}
          </p>
          {state.permission && (
            <button type="button" onClick={() => setState(read("permission"))}>
              Allow local network
            </button>
          )}
          {state.error ? <p role="alert">{state.error}</p> : null}
          {list.length ? (
            <select
              aria-label="Phone address"
              value={chosen}
              onChange={(e) => setIp(e.target.value)}
            >
              <option disabled value="">
                Select phone address
              </option>
              {list.map((o) => (
                <option key={o.ip} value={o.ip}>
                  {o.ip}
                  {/^wlan0$/i.test(o.name)
                    ? " · Wi-Fi"
                    : /^(ap|softap|swlan|wlan1)/i.test(o.name)
                      ? " · Hotspot"
                      : ""}
                </option>
              ))}
            </select>
          ) : (
            <p className="hint">No local IPv4 address found.</p>
          )}
          <p className="hint">
            Smart Sync sends only new or changed audio. Keep this screen open. Sharing stops after
            15 minutes of inactivity. Use a trusted network because transfers are unencrypted. Only
            share audio you have permission to copy.
          </p>
          <button
            className="rx-start"
            type="button"
            disabled={!chosen || !tracks.length || !!state.permission}
            onClick={() =>
              setState(read(`share:${JSON.stringify({ tracks, playlists, watchApp })}`, chosen))
            }
          >
            Share playlist
          </button>
          <div className="rx-actions">
            <button
              type="button"
              onClick={() => {
                setState(read());
                setIp("");
              }}
            >
              Refresh
            </button>
          </div>
        </>
      )}
    </section>
  );
}
