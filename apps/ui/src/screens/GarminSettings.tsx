import { useState } from "react";
import { songCount } from "../format";
import { useLibrary } from "../library/useLibrary";
import { NetworkTest } from "./NetworkTest";

const key = "runxera.garmin.playlists.v1";

function readSelection(): string[] {
  try {
    const ids: unknown = JSON.parse(localStorage.getItem(key) ?? "[]");
    return Array.isArray(ids) ? ids.filter((id): id is string => typeof id === "string") : [];
  } catch {
    return [];
  }
}

export function GarminSettings() {
  const { state, reload } = useLibrary();
  const [chosen, setChosen] = useState(readSelection);
  const [failed, setFailed] = useState(false);
  const selected = state.playlists.filter((p) => chosen.includes(p.id));
  const change = (id: string, checked: boolean) => {
    const ids = selected.map((p) => p.id).filter((value) => value !== id);
    const next = checked ? [...ids, id] : ids;
    try {
      localStorage.setItem(key, JSON.stringify(next));
      setChosen(next);
      setFailed(false);
    } catch {
      setFailed(true);
    }
  };
  return (
    <>
      <NetworkTest />
      <section className="sound-section">
        <h3 className="sound-label">Control Phone</h3>
        <p className="hint">
          Start playback on your phone. On a Forerunner 165, open Music Controls. On a 265, hold
          DOWN and choose Control Phone under Music Providers.
        </p>
      </section>
      <section className="sound-section">
        <h3 className="sound-label">Offline playlists · Forerunner 265</h3>
        <p className="hint">
          This preview saves your selection on this device. Wi-Fi transfer to the watch is not
          available yet.
        </p>
        {state.status === "loading" && <p className="hint">Loading playlists…</p>}
        {state.status === "error" && (
          <button type="button" className="ghost-btn" onClick={() => reload()}>
            Retry loading playlists
          </button>
        )}
        {state.status === "ready" &&
          (state.playlists.length === 0 ? (
            <p className="hint">Create a playlist in Library to select it here.</p>
          ) : (
            <>
              <p className="hint" aria-live="polite">
                {selected.length} of {state.playlists.length} selected
              </p>
              {state.playlists.map((p) => (
                <label key={p.id} className="settings-row garmin-choice">
                  <span className="track-text">
                    <span className="sound-label ellipsis">{p.name}</span>
                    <span className="hint">{songCount(p.trackIds.length)}</span>
                  </span>
                  <input
                    type="checkbox"
                    checked={chosen.includes(p.id)}
                    onChange={(e) => change(p.id, e.currentTarget.checked)}
                  />
                </label>
              ))}
            </>
          ))}
        {failed && <p role="alert">Could not save your selection. Check device storage.</p>}
      </section>
    </>
  );
}
