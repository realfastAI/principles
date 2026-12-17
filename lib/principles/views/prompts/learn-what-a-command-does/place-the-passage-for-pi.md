If the project has a local root `.pi/` directory or this run is from Pi, `pi_entry_file` predicts
Pi's entry file when started at the project root. Check its `status`: `selected` gives the winning
`path` and siblings it did not select by name under `shadowed`; `absent` means no root candidate;
`not_determined` gives the `reason` the CLI could not safely check. This is project-local selection,
not proof of what a particular session received. `members_in_entry_files` also includes any mapped
members at the selected Pi path.
