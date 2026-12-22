Use this when the user hands you a principle's package to bring into this project: a folder holding a `principle.json`
its publisher wrote, installed or checked out on this machine. It prints every step of the port, with each command
filled in for this project: the principles mapped here, one of which may already say what the package says, each kind of
place that carries the principle and how to judge one, where to look, how to map each place, and how to check the port.
It writes nothing.

PATH is that folder, inside this project or not. The page is Markdown, with no JSON around it, so read it as printed.

%{packages}It checks the package first. `invalid_package` names each field at fault under `fields`: the file is its publisher's, so
tell them rather than repair it. `newer_package_format` means a later version of this tool reads it. `unreadable_file`
means PATH holds no `principle.json`.

It reads a folder already on this machine: it does not fetch, publish or update a package, and names the principles a
package relies on without fetching them.
