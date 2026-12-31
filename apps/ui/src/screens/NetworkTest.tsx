import { useEffect, useState } from "react";

type Result = {
  options?: { ip: string; name: string }[];
  ip?: string;
  seconds?: number;
  code?: string;
  replies?: number;
  count?: number;
  transfers?: number;
  permission?: boolean;
  error?: string;
};

function read(action = "status", ip = ""): Result {
  try {
    const probe = window.LooptoneAndroid;
    if (!probe?.probe) return { error: "Open RUNXERA Music 1.3 on Android to run this test." };
    return JSON.parse(probe.probe(action, ip));
  } catch {
    return { error: "Unable to check the phone network." };
  }
}

export function NetworkTest({ tracks }: { tracks: { id: string; title?: string }[] }) {
  const [state, setState] = useState<Result>(() => read());
  const [mode, setMode] = useState("Wi-Fi");
  const [ip, setIp] = useState("");
  const active = state.ip;
  useEffect(() => {
    if (!active) return;
    const timer = window.setInterval(() => setState(read()), 2000);
    return () => window.clearInterval(timer);
  }, [active]);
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
      <h3 className="sound-label">FR265 · Offline audio</h3>
      {active ? (
        <>
          <p className="hint">
            {state.count
              ? `Sync playlist → enter IP and PIN. Keep this screen open for ${state.count} track(s).`
              : "On the watch, select RUNXERA Music → Download test. Enter this IP and keep this screen open."}
          </p>
          <strong className="rx-ip">{active}</strong>
          <div className="rx-score">
            <span>
              {state.count ? "PIN" : "RX Link code"} <b>{state.code}</b>
            </span>
            <span>{state.seconds}s left</span>
          </div>
          <p className="hint" role="status">
            {state.count
              ? `Files sent: ${state.transfers ?? 0}. Confirm on the watch before stopping.`
              : state.transfers
                ? `MP3 sent × ${state.transfers}. Check the watch for Offline ready.`
                : state.replies
                  ? `Requests answered: ${state.replies}. Verify the code on the watch.`
                  : "Waiting for the watch…"}
          </p>
          <button type="button" className="rx-start" onClick={() => setState(read("stop"))}>
            {state.count ? "Stop sharing" : "Stop test"}
          </button>
        </>
      ) : (
        <>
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
              ? "Connect both devices to the same home network. Choose the phone’s Wi-Fi address (usually wlan0)."
              : "Turn on this phone’s 2.4 GHz hotspot first. Save it as a Wi-Fi network on your watch. Choose the hotspot address (often ap0 or wlan1)."}
          </p>
          <p className="hint">
            Start test only — for five minutes, devices on this network can request a short test MP3
            and a random code. Your library stays private.
          </p>
          {state.permission && (
            <button type="button" onClick={() => setState(read("permission"))}>
              Allow local network
            </button>
          )}
          {state.error ? (
            <p role="alert">{state.error}</p>
          ) : list.length ? (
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
                  {o.ip} · {o.name}
                </option>
              ))}
            </select>
          ) : (
            <p className="hint">No local IPv4 address found.</p>
          )}
          <p className="hint">
            Selected downloads (up to 500 checked): {tracks.length}. Share the first 5 compatible
            MP3 or M4A files as one queue. WebM and streams are skipped. Use only audio you have
            permission to copy. The PIN expires in 15 minutes. Use a trusted network because HTTP is
            unencrypted.
          </p>
          <button
            className="rx-start"
            type="button"
            disabled={!chosen || !tracks.length || !!state.permission}
            onClick={() => setState(read(`share:${JSON.stringify(tracks)}`, chosen))}
          >
            Share playlist
          </button>
          <div className="rx-actions">
            <button
              className="rx-start"
              type="button"
              disabled={!chosen}
              onClick={() => setState(read("start", chosen))}
            >
              Start test
            </button>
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
