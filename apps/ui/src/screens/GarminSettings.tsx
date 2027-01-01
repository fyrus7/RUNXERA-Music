import { useState } from "react";
import { songCount } from "../format";
import { useDownloads } from "../library/useDownloads";
import { useLibrary } from "../library/useLibrary";
import { SmartSync } from "./NetworkTest";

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
    <SmartSync tracks={tracks} playlists={shared}>
      <section className="sync-playlists">
        <h3 className="sound-label">Share with your watch</h3>
        <p>Choose every playlist to keep. Sync replaces the previous selection on your watch.</p>
        {state.status === "loading" && <p>Loading playlists…</p>}
        {state.status === "error" && (
          <button type="button" onClick={() => reload()}>
            Retry loading playlists
          </button>
        )}
        {state.status === "ready" && !state.playlists.length && (
          <p>Create a playlist in Library and download songs first.</p>
        )}
        {state.status === "ready" && state.playlists.length > 0 && (
          <fieldset className="sync-list" aria-label="Playlists">
            {state.playlists.map((p) => {
              const count = p.trackIds.filter((id) => saved.has(id)).length;
              return (
                <label key={p.id} className="garmin-choice">
                  <input
                    type="checkbox"
                    disabled={selected.length >= 20 && !chosen.includes(p.id)}
                    checked={chosen.includes(p.id)}
                    onChange={(e) => change(p.id, e.currentTarget.checked)}
                  />
                  <span className="ellipsis">{p.name}</span>
                  <span>
                    {count === p.trackIds.length
                      ? songCount(count)
                      : `${count}/${p.trackIds.length} saved`}
                  </span>
                </label>
              );
            })}
          </fieldset>
        )}
        {ids.size > 500 && (
          <p role="alert">
            Only the first 500 unique downloads will sync. {ids.size - 500} omitted.
          </p>
        )}
        {shared.length < selected.length && (
          <p role="status">Playlists without included downloads will be skipped.</p>
        )}
        {failed && <p role="alert">Could not save your selection. Check phone storage.</p>}
      </section>
    </SmartSync>
  );
}
