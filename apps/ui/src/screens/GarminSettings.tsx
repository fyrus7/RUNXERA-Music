import { useState } from "react";
import { songCount } from "../format";
import { useDownloads } from "../library/useDownloads";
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
  const { list } = useDownloads();
  const saved = new Map(
    list.filter((d) => d.status.state === "done").map((d) => [d.track.id, d.track]),
  );
  const playlists = selected
    .map((p) => ({
      name: Array.from(p.name).slice(0, 36).join(""),
      ids: Array.from(new Set(p.trackIds.filter((id) => saved.has(id)))),
    }))
    .filter((p) => p.ids.length)
    .slice(0, 20);
  const ids = new Set(playlists.flatMap((p) => p.ids));
  const tracks = Array.from(ids)
    .filter((id) => saved.has(id))
    .slice(0, 500)
    .map((id) => {
      const track = saved.get(id);
      return {
        id,
        title: Array.from(track?.title ?? "Track")
          .slice(0, 48)
          .join(""),
        artist: Array.from(track?.artists?.map((a) => a.name).join(", ") ?? "")
          .slice(0, 40)
          .join(""),
        album: Array.from(track?.album?.name ?? "")
          .slice(0, 36)
          .join(""),
      };
    });
  const included = new Set(tracks.map((t) => t.id));
  const shared = playlists
    .map((p) => ({ ...p, ids: p.ids.filter((id) => included.has(id)) }))
    .filter((p) => p.ids.length > 0);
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
      {ids.size > 500 && (
        <p role="alert">
          Only the first 500 unique downloads in Library order will sync. {ids.size - 500}{" "}
          additional tracks will be excluded.
        </p>
      )}
      {shared.length < selected.length && (
        <p className="hint">
          {selected.length - shared.length} selected playlists have no included downloads and will
          be omitted.
        </p>
      )}
      <NetworkTest tracks={tracks} playlists={shared} />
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
          Select up to 20 playlists. Include all playlists you want to keep, then tap Share playlist
          above. The watch replaces its offline playlists only after all files arrive. Changes
          during a transfer apply next time.
        </p>
        <p className="hint">
          Deleting music on the watch leaves your phone library unchanged. Uncheck a deleted
          playlist here to keep it off the watch the next time you sync.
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
                {selected.length} / 20 playlists selected · {tracks.length} / 500 unique downloads
              </p>
              {state.playlists.map((p) => (
                <label key={p.id} className="settings-row garmin-choice">
                  <span className="track-text">
                    <span className="sound-label ellipsis">{p.name}</span>
                    <span className="hint">{songCount(p.trackIds.length)}</span>
                  </span>
                  <input
                    type="checkbox"
                    disabled={selected.length >= 20 && !chosen.includes(p.id)}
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
