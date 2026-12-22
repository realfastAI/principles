Records in principle ID's map which package it was ported from, once every place is mapped: PATH is the package's
folder, as `show-port-steps` takes it. The record says what the port did with each kind of place the package names, and
what it did not cover, so that the user, and each later audit, knows how far it reached. Give everything in one command;
adding the same package again replaces its entry under `sources`, and another package's stays.

Each value takes its own flag: a kind put in two members is `--placed KIND=MEMBER --placed KIND=MEMBER`. Several values
after one flag are refused.

- `--placed KIND=MEMBER`: KIND was put in MEMBER, a member's id as `show-principle ID --lines` prints it.
- `--left-out "KIND: REASON"`: KIND has no place here, and why. Its package's `name` for it is kept beside it.
- `--not-covered "PATH: REASON"`: a file or folder in this project that may hold a place and that the port did not read,
  or read and passed over, and why. The project's root is refused, since it would say nothing.

Every kind is either placed or left out. `invalid_source` records nothing and lists under `problems` everything to put
right: a kind unaccounted for, given both ways or not in the package, a member the map lacks, a path not in the project.

The result shows the entry under `source` and asks whether anything is still unnamed. For each kind placed,
`every_session` gives `placed_bytes`, the bytes its members' own lines hold in files every session loads, text there
before the port included, beside `publisher_bytes`, what the kind costs its publisher in every session, where the
package says: facts to weigh, not limits. `not_counted` names each member left out of that: this tool cannot find its
text, or tell when its file loads, as with one that CLAUDE.md may import. A kind the package gives no cost for is listed
only when a member has such bytes or is not counted; a member placed for two kinds counts under each. Recording a source
leaves each member's last assessment as it stands.

`show-principle ID` prints the entries under `sources`, a member moved since by its id now, and one no longer in the
map under `no_longer_mapped`.
