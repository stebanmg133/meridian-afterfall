# Inkbound Frontier

This is the Godot 4.7.2 first-person campaign and online co-op build. The public site exports it to GitHub Pages at `/godot/` whenever `main` is updated.

## Run in Godot

1. Open this folder in Godot 4.7.2 or newer.
2. Run `main.tscn`.
3. Use a game nickname and a unique password of at least 12 characters for a new account.
4. Create a co-op room and share its 8-character code with a friend using this same Godot build.

The game uses Firebase Authentication for account creation and sign-in, and Firebase Realtime Database for rooms and game state. The web API configuration is public client configuration; no server credential or password is stored in this repository. Firebase's authenticated database rules authorize room access and restrict room-state updates to the host.

## Build for the web

Install the Godot 4.7.2 export templates, open the project, then export the `Web` preset to `build/web/index.html`. The GitHub Actions workflow performs this export automatically and publishes it alongside the browser version.
