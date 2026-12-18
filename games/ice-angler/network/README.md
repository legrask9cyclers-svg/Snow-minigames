# Ice Angler multiplayer

A dedicated Godot 4.7 process matches players and simulates every rod. The desktop and Web clients use the same WebSocket protocol. There is no peer-to-peer port forwarding, client-hosted room or AI participant.

## Start a local room

Run this from the Ice Angler project directory with the Godot 4.7 console executable on the path.

```powershell
godot --headless --audio-driver Dummy --script res://network/server.gd
```

Connect to `ws://127.0.0.1:24573` on the same machine. A separate instance of the game is needed for every seat. The server itself takes no seat.

* **Public** groups players by the selected rule, most fish, total weight or market value. The first player waits. The second opens a ten-second joining window. Five seats start immediately. Dropping below two before the start resets the window.
* **Create** reserves a private room with a random six-character code. Give the code to the other players. Only the creator can start, with two through five people, even when the room fills.
* **Join** uses the code and follows the creator's rule. Codes ignore case. A private room cannot be discovered through a public queue. The code expires on start or when the creator leaves.
* A lost player during a round cancels the ranking for that room. A remaining lobby can refill unless the private creator departed. No seats are filled automatically. Equal scores receive the same rank, including shared wins.

For an authorized LAN test, set `ICE_ANGLER_BIND_IP` to the server computer's specific LAN address before launching the server. Use that address on every device. The default binds IPv4 loopback only. `ICE_ANGLER_PORT` changes the port. Serve the exported Web files through a separate HTTP server. A phone's loopback address points to the phone itself.

## What the host controls

Each room gets a shared random seed and independently simulated rods. The host applies button transitions to the fishing rules at 60 simulation ticks per second. The monotonic server clock reaches the whistle at 120 seconds, exactly 7,200 ticks. On each poll the server advances the previous input before accepting changes. It then calculates rankings from its own catches. A client cannot declare a species, catch, elapsed time, weight, value or score.

The server broadcasts rod state at 10 Hz and sends each basket only when it changes, with complete initial and final states. The client restores integer grams, cents and ranks after JSON decoding. Heartbeats remove idle connections. Limits are 128 connections per server, 512 bytes per incoming client message and 60 messages per second per seat. A stalled or invalid participant leaves its room without affecting unrelated rooms. Keep the game visible during a match because backgrounding a browser can pause the connection.

## Local TLS configuration example

HTTPS pages need a secure WebSocket endpoint. Keep the game server on loopback and configure a reverse proxy to use an already trusted local test certificate valid for `localhost`. The following is an optional [Caddy WebSocket proxy](https://caddyserver.com/docs/caddyfile/directives/reverse_proxy) configuration using an explicit [loopback bind](https://caddyserver.com/docs/caddyfile/directives/bind) and [certificate files](https://caddyserver.com/docs/caddyfile/directives/tls) outside the repository.

```caddyfile
{
    auto_https off
}

https://localhost:8443 {
    bind 127.0.0.1
    tls /absolute/path/localhost.crt /absolute/path/localhost.key
    reverse_proxy /ice-angler 127.0.0.1:24573
}
```

Use `wss://localhost:8443/ice-angler` for this local setup. Never disable certificate verification. No certificate, private key, DNS record or public endpoint is provisioned here. A production deployment still needs approved hosting, trusted HTTPS and WSS, an origin policy, abuse controls, admission and capacity monitoring, and testing on the target networks. Invitation codes are bearer access to an in-memory lobby. They are not player accounts. Rooms do not survive a server restart.

## Regression suite

```powershell
godot --headless --audio-driver Dummy --script res://network/test_rooms.gd
```

The suite uses real loopback WebSockets on TCP 24673, an accelerated host clock and test-only button inputs. It checks five clients through complete 120-second matches in all three modes. It compares the received rankings with the final catch lists and verifies that an inactive player catches nothing. Separate cases check isolated queues, invalid and late invitations, duplicate names, creator-only starts at two and five seats, a full private lobby remaining idle, public intake timing, forged-score rejection, disconnection and shared first place. These tests passed under Godot 4.7. Real phones, Internet routing, production capacity and the optional TLS example have not been verified.
