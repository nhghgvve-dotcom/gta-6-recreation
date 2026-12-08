# Coastline Legacy (Godot 3.6)

This is a separate compatibility port intended for older 32-bit Windows PCs. The main Coastline project remains on Godot 4.4.1 and is not modified by this port.

## Implemented in the current legacy milestone

- Procedural coastal city blockout, road grid, beach and collidable building shells.
- Third-person player movement, jumping, sprinting and mouse/touch camera look.
- Driveable sports car with enter/exit controls.
- Basic moving traffic vehicles.
- Pedestrian placeholders that walk along sidewalks.
- A starter mission, **The Big Score**: collect the data chip and reach the getaway marker.
- Pause menu with resume, fullscreen toggle and quit.
- Touchscreen movement, sprint, jump, enter/exit and pause buttons, plus right-side touch-drag camera look.
- Desktop keyboard and mouse controls.

## Not yet ported

The Godot 4 project has many additional systems. These still need separate Godot 3 implementations and validation: detailed player/NPC animations, full vehicle model/interior/wheel animation and deformation, traffic and pedestrian AI/collision reactions, police/wanted response, mission progression beyond the starter mission, full pause/settings/restart flow, remote phone controller, online multiplayer/lobbies, OpenXR VR, imported production assets, advanced rendering/audio polish, and the cinematic trailer pipeline.

Godot 4 APIs and nodes do not directly work in Godot 3 (including Node3D/CharacterBody3D, WebSocketPeer, SoftBody3D and the current OpenXR integration). This is therefore a staged port, not an automatic conversion. The legacy build must not be described as feature-complete yet.

## Build

Open this folder with Godot 3.6, install the matching export templates, configure a Windows Desktop export preset with the 32-bit x86 architecture, and export the Windows executable. Keep the generated PCK data file beside the executable.

The main Godot 4 project remains unchanged. The legacy script and touch UI have not yet been run in the Godot 3.6 editor or tested on a phone.
