# Phones as controllers

The TV serves one page (`assets/phone/index.html`) on the home network, port 8080, and takes the page's
WebSocket on the next port. The QR code holds the address and a 4-digit code that is new every time the
app starts. The ports open only when a QR code is first shown. Nothing goes over the internet.

- `scripts/phone/phone_server.gd` (autoload `PhoneServer`): each phone becomes gamepad number 20 to 23 and
  sends ordinary joypad events, so any game that supports gamepads supports phones.
- `PhoneServer.set_layout("BUCHNI!")` shows one big button; `set_layout()` goes back to A, B and X.
- `PhoneServer.set_layout("", true)` shows the secret card: stick, a contextual button (A), a second button (X) and text sent with
  `tell(pad, {"t": "party", "mask", "note", "tasks": [[text, progress]], "act", "slap", "can"})`.
  Optional `"radar"` draws who is watching around the player (see `PolKonaGame._radar`).
- `PhoneServer.tell(pad, {"t": "you", "name": ..., "color": ...})` colours the phone like its player.
- Quick taps are stretched to 45 ms so a slow frame cannot miss them. A phone that drops out releases
  everything and gets its old place back when it returns.
- `scripts/phone/qr_code.gd` is our own encoder (version 3-L); up to 53 characters.
- Lag: the TV holds a low-latency Wi-Fi lock (`GodotApp.java`) and the page sends a small message every
  40 ms, because a dozing Wi-Fi radio adds up to 300 ms.

# Performance

- The whole picture is drawn at the profile's height (540, 720 or 1080 lines, lowered automatically when
  slow) and enlarged by the display hardware: `GodotApp.setRenderHeight`.
- "Test vykonu" on the dashboard (`scripts/dashboard/benchmark.gd`) shows whether pixels, drawing or game
  logic is the limit on a given TV.
