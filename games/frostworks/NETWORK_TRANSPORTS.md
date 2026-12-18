# Frostworks cross-platform multiplayer

Frostworks supports two direct-connect transports for the same human-only Quick (4) and Large (12) matches. The host owns the roster, countdown, accepted construction facts, ranking, and optional AI judge. Changing transports does not change the rules or scoring.

## Join a match

| Host transport | Client address | Listener |
|---|---|---|
| ENet | `192.168.1.20` | UDP 24571 |
| WebSocket | `ws://192.168.1.20:24571` | TCP 24571 |
| Secure WebSocket via a deployed gateway | `wss://game.example.com/frostworks` | Typically TCP 443, proxied to the host's WebSocket listener |

Desktop-native players may host either transport or join either transport. Browser players on desktop and phone join using the full WebSocket URL. They cannot run the listening host from the browser. Use the desktop host's LAN IPv4 address when players are on the same network. `127.0.0.1` is only for a client running on the host machine. Native Android exports require the Android `INTERNET` permission.

The WebSocket host counts both registered and pending clients toward the same maximum capacity. Registration, auto-start at capacity, disconnection handling, deadline, snapshot validation, and the judge follow the already shared match state machine. A browser player should keep the game tab active during a live round because browsers may suspend background tabs.

## Deployment boundaries

Direct LAN hosting is available locally through the desktop listener. An internet release still needs a reachable host or relay, firewall/routing configuration, HTTPS serving for the browser build, and a WebSocket-compatible TLS gateway for a trusted `wss://` endpoint. The WebSocket client keeps Godot's normal certificate verification. There is no public lobby directory or matchmaking service installed by this prototype. Test the intended phone, browser, network and certificate before publishing.

Godot's [4.7 Web export documentation](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_web.html#networking) and [WebSocketMultiplayerPeer reference](https://docs.godotengine.org/en/4.7/classes/class_websocketmultiplayerpeer.html) describe the supported browser-client transport and server/TLS options.

## Local regression check

Run `--headless --script res://tests/network.gd` from the project in an isolated `APPDATA` profile. It uses independent client and server multiplayer trees with actual loopback sockets. It runs 4- and 12-player rounds with ENet and WebSocket, rejects excess connections, checks synchronized countdowns and identical authoritative standings, and exercises pre-start rejoin and mid-match disconnection on both transports. The suite passed with both the offline rubric and the local mock design judge, including consistent judge source labels across every client. It does not start a public listener or use a paid judging API. Native loopback coverage is separate from on-device browser and public-internet testing.
