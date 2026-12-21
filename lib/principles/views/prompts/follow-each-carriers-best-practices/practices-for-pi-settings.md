# Pi settings: limit which project resources Pi loads

Check which Pi settings change the project's active resources. Keep paths project-local where
possible, resolve relative paths from `.pi/`, and check that exclusions leave the intended resource
enabled or disabled. Keep credentials out of shared settings and diagnostic output.

## Verify the change

- Compare the enabled project resources before and after in a trusted root launch. Use a scratch
  project for changes that could activate extension code.
- A settings file configures Pi; its JSON text does not become model instructions. Check the text of
  the selected resource separately if it reaches context.
- Check what happens when a setting is missing or malformed. Do not silently broaden project
  resource loading to make a check pass.

Sources, long, so search them for what you change; this page covers what they omit: Pi's `docs/configuration.md`, in its installed package.
