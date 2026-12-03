For each finding, say in its `reason` where it escaped: which earlier carrier, check or audit should have caught it,
and whether the user hit it first. A text fix removes one case; answer the escape with a countermeasure that catches
its kind from now on: move the rule to a carrier that loads when it applies, add a failing check or a hook on an event
that can block, or map the missing member. Make it now, or keep the finding fixed and give the countermeasure as its
`unfixed_part`, deferred with a write-up. Say why when none is needed. The next full audit asks whether the kind came
back.
