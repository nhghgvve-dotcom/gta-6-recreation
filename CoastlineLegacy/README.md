# Coastline Legacy (Godot 3.6)

This is the start of a separate compatibility port intended for older 32-bit Windows PCs. The main Coastline project remains on Godot 4.4.1.

## Current port milestone

The Godot 3.6 project currently contains:
- A procedural low-poly coastal city blockout with roads and collidable buildings.
- Third-person keyboard movement, mouse camera, and jumping.
- A basic driveable car with enter/exit controls.
- A lightweight GLES3 renderer target.
- On-screen mobile movement buttons, jump and enter/exit controls, plus right-side touch-drag camera look on touchscreen devices.
- Desktop keyboard and mouse controls remain available.

## Important

This is an initial playable foundation, not yet a complete feature-for-feature port. The Godot 4 project uses APIs and nodes that do not exist in Godot 3 (including Node3D/CharacterBody3D, WebSocketPeer, SoftBody3D, and the Godot 4 OpenXR integration). Those systems need separate Godot 3 implementations. Imported GLB assets, advanced lighting, multiplayer, police systems, VR, mobile controls, and the cinematic trailer are not included in this first legacy milestone.

## Build

Open this folder with Godot 3.6, install the matching export templates, configure a Windows Desktop export preset with the 32-bit x86 architecture, and export the Windows executable. Keep the generated PCK data file beside the executable.

The main Godot 4 project is unchanged.
