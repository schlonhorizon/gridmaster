#!/usr/bin/env bash
# Laedt Godot 4.8 nach .werkzeuge/ und gibt den Pfad aus
set -euo pipefail
cd "$(dirname "$0")/.." && mkdir -p .werkzeuge && cd .werkzeuge
[ -x godot ] || { curl -fsSL -o g.zip https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip; unzip -qo g.zip; mv Godot_v4.8-stable_linux.x86_64 godot; chmod +x godot; rm g.zip; }
echo "$PWD/godot"
