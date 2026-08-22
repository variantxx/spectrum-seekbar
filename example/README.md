# spectrum_seekbar example

This example shows `spectrum_seekbar` connected to a real audio source through `flutter_soloud`.

It demonstrates:

- `SpectrumSeekBar.live` for frames streamed from the current audio buffer.
- `SpectrumSeekBar.waveform` for precomputed waveform samples.
- `onSeek` with `SpectrumSeekDetails.position` for direct player seeking.
- Visual variants for playhead, mirrored bars, flat-bottom bars, and center line.

## Run

```bash
flutter pub get
flutter run -d chrome
```

You can also run it on another Flutter-supported platform. The app loads a remote sample MP3, so it needs network access.
