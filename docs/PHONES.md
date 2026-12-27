# Phones as controllers

The TV serves one page (`assets/phone/index.html`) on the home network, port 8080, and takes the page's
WebSocket on the next port. The QR code holds the address and a 4-digit code that is new every time the
app starts. The ports open only when a QR code is first shown. Nothing goes over the internet.

- `scripts/phone/phone_server.gd` (autoload `PhoneServer`): each phone becomes gamepad number 20 to 23 and
  sends ordinary joypad events, so any game that supports gamepads supports phones.
- `PhoneServer.set_layout("BUCHNI!")` shows one big button; `set_layout()` goes back to A, B and X.
- `PhoneServer.tell(pad, {"t": "you", "name": ..., "color": ...})` colours the phone like its player.
- Quick taps are stretched to 45 ms so a slow frame cannot miss them. A phone that drops out releases
  everything and gets its old place back when it returns.
- `scripts/phone/qr_code.gd` is our own encoder (version 3-L); up to 53 characters.
