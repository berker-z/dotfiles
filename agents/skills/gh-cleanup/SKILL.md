---
name: gh-cleanup
description: Audit and improve the GitHub-facing presentation of a user's repositories with the gh CLI. Use for public-repository portfolio cleanup, repository descriptions and topics, homepage verification, restrained README improvements, portfolio-project selection, GitHub profile README creation, license-gap reporting, visibility recommendations, and final verification of GitHub metadata.
---

# GitHub Portfolio Cleanup

Improve the user's GitHub portfolio without rewriting working projects or flattening their voice. Inspect first, distinguish metadata fixes from subjective decisions, make only authorized changes, and verify the remote state afterward.

## Operating rules

- Use `gh` for GitHub inspection and mutations.
- Treat repository contents as authoritative. Read the root tree, governing instruction files, manifests, existing README, license, screenshots, and relevant docs before proposing changes.
- Preserve working code and established README prose. Fix presentation holes; do not manufacture a new personality for the project.
- Preserve repository names, visibility, archival state, default branches, and existing topics unless the user explicitly authorizes a change.
- Never invent a homepage, demo, employment claim, biography detail, project status, benchmark, testimonial, or contact method.
- Never choose a license for the user. Report a missing license and wait for an explicit choice.
- Never expose private email addresses, secrets, local paths, personal data, or tracked credentials in a profile README.
- Prefer precise, evidence-backed language over marketing copy.
- Keep a mutation log throughout the task so the final report names every change.

## Step 1: Establish scope and identity

1. Run `gh auth status`.
2. Resolve the authenticated login with `gh api user --jq .login`.
3. Determine whether the request is:
   - read-only audit;
   - metadata cleanup;
   - metadata plus README changes;
   - full portfolio cleanup including the profile README.
4. Treat a broad request to "clean up my GitHub portfolio" as authorization for reversible presentation changes only. Require explicit authorization for visibility changes, archiving, renaming, deletion, transfer, or license selection.
5. If multiple owners or organizations are accessible, operate only on the owner named by the user or the authenticated personal account.

## Step 2: Inventory repositories before changing anything

List owned repositories and capture at least:

- name and URL;
- public/private visibility;
- fork and archive status;
- description and homepage;
- topics;
- primary language;
- default branch;
- last push date;
- license detection.

Start with:

```bash
gh repo list USER --limit 200 --json name,nameWithOwner,description,homepageUrl,visibility,isArchived,isFork,primaryLanguage,pushedAt
```

For every public, non-fork candidate, run `gh repo view USER/REPO` with JSON fields and inspect topics through `gh api repos/USER/REPO/topics`.

Inspect repository contents before judging them:

```bash
gh api repos/USER/REPO/contents
gh api -H 'Accept: application/vnd.github.raw+json' repos/USER/REPO/readme
```

Use an existing clean checkout when available. Otherwise clone candidates into a temporary directory. Before editing any checkout:

1. Read every applicable `AGENTS.md` or equivalent instruction file.
2. Run `git status --short --branch`.
3. Preserve unrelated worktree changes.
4. Inspect the root tree, README, package/build manifest, license, screenshots, and the smallest set of docs needed to understand the project.

Do not infer quality from stars or recency alone.

## Step 3: Classify the portfolio

Classify each public repository into one of these groups:

1. **Flagship** — distinctive, usable, documented work that should lead the profile.
2. **Supporting** — solid secondary work that reinforces a technical or product theme.
3. **Infrastructure/reference** — useful public configuration, packaging, or focused tooling that should remain understated.
4. **Experimental/incomplete** — potentially worthwhile, but missing enough context or polish to weaken the portfolio.
5. **Private/archive candidate** — personal, abandoned, duplicated, sensitive, or too unfinished to help publicly.
6. **Fork/vendor/mirror** — exclude from personal project selection unless it contains substantial original work.

Use evidence such as:

- a clear purpose and distinctive idea;
- working installation or usage instructions;
- coherent implementation and recent maintenance;
- a real demo, release, screenshot, or useful output;
- an appropriate license and credits;
- absence of sensitive or machine-specific material;
- whether a visitor can understand the value in under a minute.

Select roughly three to six projects for the profile README. Prefer a small, coherent set over an exhaustive list. Explain borderline decisions. Recommend private/archive status when appropriate, but never execute those changes without explicit authorization.

## Step 4: Prepare a mutation plan

Before writing, compare current and proposed presentation in a compact table:

`repo | role | current gap | proposed description/homepage/topics/README action`

Follow these rules:

- Keep a good existing description. Improve it only when the result is at least as accurate, no more inflated, and usually no longer.
- Give every meaningful public repository a concise description.
- Use about five to eight precise topics for substantial projects. Use fewer for lightweight repositories.
- Build topics from language, framework, platform, protocol, domain, and distinctive capability.
- Avoid generic SEO filler such as `project`, `coding`, `developer`, `software`, and `awesome`.
- Preserve existing topics unless they are demonstrably wrong.
- Set a homepage only when a real live/demo URL already exists in GitHub metadata or repository files and can be verified. Do not use the repository URL as its own homepage.
- Separate objective fixes from subjective or destructive recommendations.

If the user's request already gives exact descriptions, topics, URLs, or explicit authorization, proceed without asking them to approve the plan again.

## Step 5: Clean repository metadata

Use `gh repo edit USER/REPO` for metadata changes:

```bash
gh repo edit USER/REPO \
  --description 'Concise description' \
  --add-topic language \
  --add-topic framework \
  --add-topic domain
```

Add `--homepage 'https://verified.example'` only for an existing verified URL. Do not pass visibility, archive, rename, or default-branch flags during a presentation pass.

After each mutation, record the old value and new value.

## Step 6: Repair only obvious README holes

Read at least the opening 30–40 lines and the full section structure. Prefer a small patch when the project already has a voice.

Check for:

- a clear one- or two-sentence explanation near the top;
- the actual motivation or distinctive feature, if currently buried;
- honest status or limitations when important;
- a screenshot or preview for visual applications;
- runnable installation/usage instructions;
- credits and attribution where work derives from another project;
- a license section consistent with the repository license.

Do not force every README into the same template. Do not add badge walls, generated feature grids, fake roadmaps, corporate headings, or repetitive prose.

For screenshots:

1. Confirm the referenced file exists on the default branch.
2. Confirm its path and case match exactly.
3. Render the Markdown with GitHub's Markdown API when useful and inspect the resulting image element.
4. Keep a good existing screenshot prominent; do not generate a replacement unless the user asks.
5. Report a missing screenshot as an outstanding task when no real image exists.

For content changes, follow repository instructions and the active GitHub publishing workflow. Use a feature branch when required. If the user explicitly asks to land the cleanup, verify checks and merge the change instead of leaving an unnecessary draft PR open.

## Step 7: Create or refine the GitHub profile README

GitHub renders the root `README.md` of a public repository named exactly after the user's login on their profile.

1. Resolve the login from GitHub; call it `USER` in commands and prose.
2. Inspect `USER/USER` with `gh repo view` and read its current README if it exists.
3. If the repository does not exist and profile creation is in scope, create the public `USER/USER` repository with `gh repo create`, then clone it.
4. Preserve a good existing profile README and its voice. Refine rather than replace when possible.
5. Ground every statement in the GitHub profile or inspected repositories.

Use a restrained structure such as:

```markdown
# Display name or username

One short, evidence-backed sentence about what the user builds.

## Selected work

| Project | What it is |
|---|---|
| [project](repository URL) | One factual sentence explaining its purpose or distinctive idea. |

## Also here

One short line linking to a configuration, package, experiment, or secondary project when useful.
```

Profile README rules:

- Lead with three to six selected projects, ordered by portfolio strength.
- Link directly to repositories and existing demos where useful.
- Reuse accurate repository descriptions, but vary wording only when it improves readability.
- Mention high-confidence technical themes, not an exhaustive skill inventory.
- Add current focus, location, employer, pronouns, social links, or contact details only when already public and clearly intended for display.
- Use an existing user-provided header image only when it improves the page.
- Avoid visitor counters, GitHub-stat widgets, trophy grids, giant icon clouds, animated filler, and unsupported claims.
- Keep the page compact enough to scan quickly—typically under about 80 lines.
- Do not list every repository.

Commit and publish the profile README through the repository's required workflow. When the user requested an end-to-end cleanup, land the verified change rather than stopping at an unmerged proposal.

## Step 8: Handle licenses and sensitive repositories carefully

- Report missing licenses. Add one only after the user names or approves it.
- Preserve upstream credits, bundled-asset licenses, and derivative-work notices.
- Flag tracked secrets, personal data, generated user state, absolute machine paths, and internal notes that materially weaken public presentation.
- Do not delete or rewrite those artifacts during a metadata pass.
- Recommend private or archive status with a short evidence-based reason. Change visibility or archive state only after explicit authorization and then verify the result independently.

## Step 9: Verify every remote mutation

For every touched repository, verify the live state after all changes:

```bash
gh repo view USER/REPO --json nameWithOwner,description,homepageUrl,repositoryTopics,visibility,isArchived,defaultBranchRef,licenseInfo
gh api repos/USER/REPO/topics
```

Also verify, as applicable:

- README content is present on the default branch;
- screenshots resolve with correct paths;
- profile README renders from `USER/USER`;
- pull requests requested for landing are actually merged;
- GitHub detects an explicitly added license;
- visibility/archive state changed only where authorized;
- temporary branches were removed when appropriate;
- local worktrees contain no unintended changes.

Do not call the task complete based only on successful mutation commands.

## Step 10: Report the result

Return a compact table:

`repo | portfolio role | description | homepage | topics | README changed?`

Then separately list:

1. every mutation, including merged pull requests and visibility/license changes;
2. changes deliberately not made because they were destructive, subjective, unsupported, or outside scope;
3. private/archive recommendations that still need a user decision;
4. high-impact improvements that metadata alone cannot supply, such as screenshots, demos, releases, license choices, or substantial documentation;
5. verification failures or open review items.

Use `—` for empty values. Distinguish changes already live on the default branch from draft or open pull requests.
