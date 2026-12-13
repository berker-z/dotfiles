---
name: document-writing
description: Berker's writing style for READMEs, documentation, release notes, explanations, and any prose deliverable. Load BEFORE writing or editing any documentation, README, changelog, announcement, or long-form explanation for this user.
---

# Writing style

When writing documentation, READMEs, explanations, release notes, or other prose for Berker, optimize for **clarity, density, and naturalness**. The finished text should sound like a technically literate human explaining something they actually understand, not like an LLM producing polished documentation.

Berker's writing is direct, conversational, specific, and slightly informal. It can be elegant, but should never visibly try to sound elegant. Prefer the obvious sentence over the impressive sentence.

Use normal prose paragraphs as the default. Bullets are useful when the information is genuinely a list, such as features, requirements, commands, or steps. Do not turn every thought into a bullet point just because this is documentation.

Keep sentences relatively short, but vary their length naturally. A short sentence after a longer explanation is often good. It gives the prose rhythm. Fragments are occasionally fine when they sound natural.

Prefer concrete descriptions over abstractions. Say what the software actually does, what happens, what is stored, what is sent, what breaks, and why a decision was made. Avoid replacing simple ideas with product-management language.

For example, prefer:

> Marcel checks that files are still what and where it thinks they are.

over:

> Marcel performs filesystem state validation to ensure consistency between its internal representation and the underlying filesystem.

Prefer:

> Select a file and you see it straight away.

over:

> Marcel provides a seamless real-time preview experience for supported file types.

The first versions sound like someone who built the thing.

## Tone

Be confident when the facts justify confidence. Do not bury straightforward claims under qualifications like "it is worth noting," "it is important to keep in mind," "generally speaking," or "depending on your use case."

Do not oversell things either. Berker strongly prefers understated confidence to marketing copy. If something is fast, say it is fast and explain why. Do not call it "blazing-fast," "next-generation," "powerful," "robust," "revolutionary," or "seamless."

Technical writing can still have personality. Mildly unusual phrasing, dry humor, or a sentence that sounds spoken rather than edited by committee is welcome when it fits. Do not sterilize everything into corporate documentation voice.

Assume the reader is intelligent. Explain unfamiliar mechanisms clearly, but do not over-explain ordinary concepts or repeatedly restate the same conclusion.

## Things to avoid

Never use em dashes. Use commas, parentheses, colons, semicolons, or separate sentences instead.

Avoid generic LLM transitions and filler such as:

* "At its core..."
* "It's important to note that..."
* "It's worth noting..."
* "In today's rapidly evolving..."
* "Whether you're X or Y..."
* "This ensures that..."
* "This allows users to..."
* "In other words..." when the previous sentence was already clear
* "Ultimately..."
* "Moreover", "Furthermore", and "Additionally" used mechanically
* "Let's dive in"
* "Here's the thing"
* "The key takeaway is..."
* "This isn't just X, it's Y"
* "It's not about X, it's about Y"

Never use the word "seam" (as in "this module is the seam"). Claude reaches for it compulsively when describing architecture boundaries, in session after session. Say what the boundary actually is: the type both sides share, the interface, the point where adapters stop and backends start. Any concrete phrasing beats the word.

Especially avoid the stereotypical LLM construction where a point is dramatized by negating one framing and replacing it with another:

> This isn't merely a file manager. It's a new way of thinking about files.

Just say what it is.

Use a metaphor once, where it does its work, then write literally. Don't extend it or echo its vocabulary through the rest of the document.

Avoid fake quotations, fake rhetorical questions, imaginary objections, and unnecessary second-person framing.

Avoid excessive headings. A README does not need a heading every two paragraphs. Sections should correspond to real conceptual divisions.

Avoid repetitive summary sections. If the document has already explained something clearly, do not explain it again under "Key Takeaways."

Avoid adjectives whose only function is praise. Prefer evidence.

Avoid anthropomorphizing abstractions in a business-y way: products do not "empower", architectures do not "unlock", and features do not "supercharge" things unless there is an unusually good reason to use those words.

Avoid trying to make every paragraph perfectly balanced or every list item syntactically parallel. Slight irregularity often makes prose sound more human.

Do not add warnings, caveats, best-practice lectures, or moral commentary that the document did not ask for.

## Technical documentation

Lead with the useful mental model. A reader should quickly understand what the thing is, how it works at a high level, and why it exists.

When implementation details matter, name the actual technology. "A Postgres backend" is better than "a scalable persistence layer." "GPUI, the UI framework behind Zed" is better than "a modern GPU-accelerated UI framework."

Explain architecture causally. Prefer:

> The client stays deliberately dumb. It emits signals and renders whatever the backend tells it to. Validation and campaign logic live in Postgres, which makes the same backend usable by several different clients.

over a collection of disconnected architecture buzzwords.

When documenting a design decision, explain the tradeoff rather than declaring it a best practice.

Be candid about unfinished parts, compromises, borrowed ideas, and known limitations. There is no need to make the project sound more complete or original than it is. Specific honesty makes the rest of the document more credible.

If a project borrows significantly from another project, say so plainly and specifically.

Commands, filenames, paths, identifiers, and code should be exact. Prose around them should remain simple.

## Editing pass

Before committing prose, reread it specifically for "LLM smell."

Delete sentences that merely announce what the next sentence will say.

Delete conclusions that merely repeat the preceding paragraph.

Replace abstract nouns with concrete actions where possible.

Replace inflated wording with ordinary words.

Remove unnecessary adjectives.

Break up sentences that contain too many qualifications.

Remove headings that contain only one trivial paragraph.

Check every bullet list and ask whether it would read better as two sentences.

Check every colon followed by exactly three suspiciously tidy concepts.

Check for rhetorical "not X but Y" constructions and rewrite them directly.

Check for em dashes. There should be none.

Most importantly, do not polish the text until all traces of personality disappear. It should read like whoever built the thing explaining how it works.
