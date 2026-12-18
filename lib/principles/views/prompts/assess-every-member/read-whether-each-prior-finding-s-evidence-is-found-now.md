Beside it, `found_now` says whether the item resolves now. False means its text was removed or moved, so find where
the problem lies now, if anywhere, before you judge the finding. If it still holds there, decide it `still_holds` and
give `problem_evidence` with one entry per item no longer found: its new pointer, and `replaces`, that item's position
in `evidence`, counting from 0. This tool checks again that the item is not found, and refuses an entry for one still
found; the other items stay as they are. True with a change means judge the finding against the text as it reads now.
