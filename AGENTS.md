# AGENTS.md

Single source of truth for agents working on **lock-manager**.

An event-driven lock manager for stateless ABAP web apps: it decouples lock ownership from the HTTP session.

## What this repository is

A **source** repository in the abap2UI5 ecosystem: humans and agents edit here,
and CI gates every change. It is installed with abapGit and depends on the
[abap2UI5](https://github.com/abap2UI5/abap2UI5) core at runtime.

## Layout

| Path | Contents |
| --- | --- |
| `src/` | The lock manager (`z2ui5_cl_lock_manager`), the SM12-style browser app, a sample, and the two registry tables (`z2ui5_t_05`, `z2ui5_t_06`) |
| `src/z2ui5_cl_lock_context`, `src/z2ui5_cx_lock_error` | Utility context and its exception — **vendored copies from abap-util, see below** |

The kernel `ENQUEUE_*` is bound to the calling session and dies with the HTTP
roundtrip. This addon funnels every lock request through a background user that
holds the kernel enqueue, and keeps a persistent registry of who locked what —
so a lock can outlive the request that took it.

## The utility copy principle

`z2ui5_cl_lock_context` is a **renamed copy** of `zabaputil_cl_util_util_context`
from the [abap-util](https://github.com/abap-util/abap-util) master catalog,
**trimmed to the members this repository uses** plus the private and
protected helpers, types and constants they need (transitively).
`z2ui5_cx_lock_error` is `zabaputil_cx_util_util_error`, renamed and copied as-is.
abapGit has no dependency management, so utilities are vendored, not referenced.

**Every SAP API call goes through `z2ui5_cl_lock_context`** - the manager and
the SM12 app call no function module, read no SAP table and make no
authority check of their own:

| Need | Context method | Caller |
| --- | --- | --- |
| call an `ENQUEUE_*` / `DEQUEUE_*` module (typed by its interface; `FOREIGN_LOCK` = subrc 1) | `lock_call_function` | manager (`call_lock_function`, the handler guard on `E_TABLE`) |
| is it the module of an active lock object | `lock_check_function` | manager (`is_lock_function` adds the enqueue/dequeue distinction) |
| the `DEQUEUE_*` of an `ENQUEUE_*` | `lock_get_dequeue_by_enqueue` | manager |
| the tables of a lock object (`MODE_<table>`), the lock object suggestions | `lock_get_objects` | manager, SM12 app |
| read and delete lock entries (`ENQUEUE_READ`, `ENQUE_DELETE`) | `lock_read`, `lock_delete_entries` | manager (`read_sm12_locks`), SM12 app |
| request id | `uuid_get_c32` | manager |
| start the handler job (`BP_EVENT_RAISE`) | `job_event_raise` - a failure is tolerated | manager |
| `S_ADMI_FCD` (`ENQ`, `ENQA`; no `ACTVT`, so `activity = ''`) | `auth_check` | SM12 app |
| client and user suggestions | `sys_get_clients`, `user_get_list` | SM12 app |

What stays in the manager is its own flow: the registry tables
`z2ui5_t_05` / `z2ui5_t_06`, `COMMIT WORK`, `WAIT`, `sy-uname`. The
`MODE_*`, `_SCOPE = 1` and `_WAIT` parameters are the manager's decision and
go to `lock_call_function` as parameters. The constructor of
`z2ui5_cx_lock_error` calls `msg_get_t` and a few RTTI helpers, which is why
the copy carries the message and RAP helpers too.

1. **Nothing of abap2UI5-ext.** `z2ui5_cl_util*` and `z2ui5_cx_util_error`
   left the core with its `src/99/01` for abap2UI5-ext; every
   utility call goes through `z2ui5_cl_lock_context`, every utility exception
   is `z2ui5_cx_lock_error`.
2. **New methods are added locally** to `z2ui5_cl_lock_context`; if abap-util
   already has the method, copy it from there with its private helpers.
3. **Periodic AI sync-back** merges what was added or fixed here into abap-util.
4. **Keep the copies close to the master.** `abaplint.jsonc` excludes the
   copies from the style rules the master does not follow
   (`prefer_raise_exception_new`, `cyclomatic_complexity`, `catch_and_raise`
   for both; for the context class also `abapdoc_html_tag`,
   `ambiguous_statement`, `change_if_to_case`, `dangerous_statement`,
   `db_operation_in_loop`, `max_one_statement`, `no_yoda_conditions`,
   `rfc_error_handling`, `subrc_after_assign`, `classic_exceptions_overlap`); do not reformat them. Every
   other file of this repository is held to all of them.

`.github/abap-util.json` names the copies and their masters for abap-util's
`sync-check`: with abap-util checked out next to this repository,
`node ../abap-util/.github/scripts/sync-check.mjs --consumer . --report`
lists every method whose body or declaration differs from the master and
every method only this copy has. `commit` is the abap-util commit the copies
match: run the script without `--report` at that commit and it fails on any
difference that is not named under `settled` or `own`. After a refresh, set
`commit` to the commit the copies were taken from.

**The rule, both ways: a fix never lives in one place only.** A fix or a method
made in a copy here goes up into abap-util, and the copies here take abap-util's
current state. The job `sync` of `ci` runs the script at the manifest's commit on
every pull request and fails on a change that was not synced back; abap-util's
workflow `consumers` fails while the copies here are behind its `main`.

## Dependencies

- [abap2UI5](https://github.com/abap2UI5/abap2UI5) — the framework

There is no version pin on any of them — abaplint resolves each from its `main`
branch. That is why `ci` also runs on a weekly schedule: a rename
upstream breaks this repository silently, and with no pull request open nothing
else would notice.

## Build and verify

```sh
npm ci
npm run check
```

`npm run check` runs exactly what CI runs. See [CONTRIBUTING.md](CONTRIBUTING.md)
for what each gate proves and how the abap2UI5-linter baseline works.

## CI

CI comes from the shared CI template of abap2UI5-addons (reusable workflows in
[rap-runtime](https://github.com/abap2UI5-addons/rap-runtime/blob/main/.github/ci/README.md),
pinned by commit in the `uses:` lines and moved by `bump-deps`):

* `ci` - on every push to `main`, every pull request, weekly and by hand,
  one job per check: `check / abaplint (./abaplint.jsonc)`, `check / rename`
  and `check / abap2ui5lint` (render gate on; on `main` the two README
  badges are published to the branch `badges`). These are the required
  status checks of the branch protection. Also `check / npm run check:702`,
  the 7.02 gate of a pull request (`.github/scripts/check-702.sh` downports
  a scratch copy of `src/` in `build/702` and lints it with
  `.github/abaplint/abap_702.jsonc`; `src/` is never rewritten).
* `ci-702` - on every push to `main` `npm run auto_downport`, a force-push
  to the branch `702`, then abaplint on that branch
  (`.github/abaplint/abap_702.jsonc`). Never commit to `702` by hand.
* `build-rename` (manual), `bump-deps` (monthly; the
  template pin moves only with the `DEPS_TOKEN` secret).

**No ABAP Cloud lint, on purpose.** The lock manager is classic ABAP by
design: a background report (`z2ui5_re_lock_background`, selection screen,
`WRITE`), a background event and the kernel `ENQUEUE_*` function modules
(both through the context class), DDIC types such as `FUNCNAME` in its
tables - abaplint for ABAP Cloud reports 96 issues. No `unit` job: there are no ABAP Unit tests yet. No
`.github/deps.json`: no sibling addon.

## Views

Views are built with **`z2ui5_cl_ui5_view_builder`**, the core's generic builder
in `src/02`: `ele` (add a child and descend), `tag` (add a child and stay), `a`
(set an attribute on the element the chain points at), `end` (ascend),
`stringify` (render from the root).

Three rules that are easy to get wrong:

1. **`a( )` targets the last child** once a node has children, so a control's
   attributes belong immediately after the `ele( )`/`tag( )` that opened it.
2. **An ABAP boolean goes into `b =`.** Through `v =` an `abap_false` renders as
   an empty string, and UI5 reads an empty string as true.
3. **The root declares its own namespaces.** The frozen builder collected them
   and wrote the `xmlns` attributes itself; this one does not, and a prefix that
   is used but not declared makes the whole view fail to parse — a blank screen,
   not a bad layout. An aggregation tag takes the namespace of *its own control*:
   under `<form:SimpleForm>` it is `<form:content>`, never `<content>`.

The frozen `z2ui5_cl_xml_view` is gone from here and must not come back. It sits
in abap2UI5-ext (the core's `src/99` until 1.151.0), outside the released API,
and the view gate can read nothing built with it.

## Conventions

- Classes are named `z2ui5_cl_lock_*`. No check enforces the prefix
  (`object_naming` only requires `^Z2UI5_C(L|X)`) - keep to it in review.
- English for code, comments, commit messages, pull requests and issues.
- All text files are LF-only (`.gitattributes`).
- The ecosystem-wide rules — workflow and npm-script naming, toolchain versions,
  which documentation files exist, commit style — live in
  [CONVENTIONS.md](https://github.com/abap2UI5/abap2UI5/blob/main/.github/shared/CONVENTIONS.md)
  and bind this repository too.

## Namespace rename

`npm run rename` (CI: the `rename` job of `ci`) and the manual `build-rename` workflow
are abap2UI5's namespace rename for this addon - `.github/scripts/rename.mjs`,
the same file in every addon that has one. Every `z2ui5_` object becomes
`<name>_...`, for a customer name such as `ZMYUI5` or a registered namespace
such as `/CA2UI5/` (at most 10 characters), and so does every reference to
abap2UI5 and to the addons this one builds on: the branch `rename_<name>` runs
on an abap2UI5 renamed with the same name by its own `build-rename`. What
follows from it:

- Every object name has at most 25 characters (a transparent table
  11, an ICF node 10) - 30 minus what the longest new name adds.
- No literal names a `z2ui5_` object: the rename rewrites references, never a
  literal. Derive the name - from a typed reference, or behind the prefix of
  the class's own name.
- A change that spans several repositories: `RENAME_DEPS_FROM=<dir> npm run
  rename` takes the dependencies from the clones in `<dir>`.
