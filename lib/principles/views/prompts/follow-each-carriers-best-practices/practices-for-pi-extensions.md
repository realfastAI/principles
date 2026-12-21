# Pi extension entries: run and report only when needed

Check which Pi event runs the Pi extension, when its API can block or add context, and what happens on
failure. Keep event work bounded and keep secrets out of messages and diagnostics. Extension code
runs in the trusted project; its source is not automatically part of the model's context.

## Verify the change

- Identify the entry Pi resolves, whether a top-level file, an index, a manifest entry or a path in
  project settings. An imported helper is not another entry.
- Run the real event in a scratch project. If the extension adds a message, inspect what reaches
  the session and check that other calls stay quiet.
- Verify that the extension can be disabled or removed without leaving a duplicate event handler.

Sources, long, so search them for what you change; this page covers what they omit: Pi's `docs/extensions.md`, in its installed package.
