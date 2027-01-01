import type { Track } from "@looptone/core";
import { useEffect, useState } from "react";

export function Mp3Export({ tracks }: { tracks: readonly Track[] }) {
  const bridge = window.LooptoneAndroid;
  const [status, setStatus] = useState(() => bridge?.exportMp3?.("") ?? "");
  const running = status.startsWith("Running");
  const [open, setOpen] = useState(running);
  const [chosen, setChosen] = useState(new Set<string>());
  const selected = tracks.filter((track) => chosen.has(track.id));

  useEffect(() => {
    if (!running) return;
    const timer = window.setInterval(
      () => setStatus(window.LooptoneAndroid?.exportMp3?.("") ?? ""),
      700,
    );
    return () => window.clearInterval(timer);
  }, [running]);

  if (!bridge?.exportMp3 || (!tracks.length && !running && !status)) return null;
  function send(request: string) {
    setStatus(bridge?.exportMp3?.(request) ?? "Export unavailable");
  }
  function start() {
    send(
      JSON.stringify(
        selected.map(({ id, title, artists }) => ({
          id,
          title,
          artist: artists.map((artist) => artist.name).join(", "),
        })),
      ),
    );
  }

  return (
    <section className="mp3-export">
      <button
        type="button"
        className="ghost-btn"
        aria-expanded={open}
        onClick={() => setOpen(!open)}
      >
        {open ? "Close MP3 export" : "Export MP3"}
      </button>
      {open && (
        <>
          <p className="muted">Save copies in Download/RUNXERA Music · Android 10+</p>
          {!running && (
            <>
              <button
                type="button"
                className="ghost-btn"
                onClick={() =>
                  setChosen(
                    new Set(selected.length === tracks.length ? [] : tracks.map((t) => t.id)),
                  )
                }
              >
                {selected.length === tracks.length ? "Clear selection" : "Select all"}
              </button>
              <div className="mp3-tracks">
                {tracks.map((track) => (
                  <label key={track.id}>
                    <input
                      type="checkbox"
                      checked={chosen.has(track.id)}
                      onChange={() => {
                        const next = new Set(chosen);
                        if (next.has(track.id)) next.delete(track.id);
                        else next.add(track.id);
                        setChosen(next);
                      }}
                    />
                    <span className="track-text">
                      <span className="ellipsis">{track.title}</span>
                      <span className="muted ellipsis">
                        {track.artists.map((a) => a.name).join(", ")}
                      </span>
                    </span>
                  </label>
                ))}
              </div>
              <button
                type="button"
                className="ghost-btn"
                disabled={!selected.length}
                onClick={start}
              >
                Save MP3 ({selected.length})
              </button>
            </>
          )}
          {running && (
            <button type="button" className="ghost-btn" onClick={() => send("cancel")}>
              Stop export
            </button>
          )}
        </>
      )}
      {status && <p role="status">{status}</p>}
    </section>
  );
}
