class_name PhysicsLayers
extends RefCounted
## Máscaras de bits das camadas de física 3D.
##
## Devem espelhar os nomes definidos em Project Settings > Layer Names >
## 3D Physics. Use estas constantes em código em vez de números soltos.

const WORLD := 1 << 0
const PLAYER := 1 << 1
const ENEMIES := 1 << 2
const PROJECTILES := 1 << 3
const INTERACTABLES := 1 << 4
const TRIGGERS := 1 << 5
const PICKUPS := 1 << 6
const CAMERA_BLOCKERS := 1 << 7
