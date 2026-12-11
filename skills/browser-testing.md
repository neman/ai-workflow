# Browser testing

How an agent runs a test plan or a set of checks through a browser on a test environment: which tool, how it gets in, what it may do and what it hands back. The record of a run is a testing session (`../backlog.md` "Testing sessions"). The project's values (allowed addresses, the account, actions left out, the secrets file, what shifts the layout, where the session token is) come from the profile's `Browser testing` field (`AGENTS.md` of the backlog), which may point to a project doc that holds them; the language of every text written comes from the profile.

## Who does what

A subagent on a cheaper model drives the browser and writes the run record; the main session gives it the scenarios, reads the record and writes the tickets. The subagent's report carries every step's outcome and the exact on-screen text it was judged by. The board stays read-only for both: findings become tickets in the backlog.

One subagent runs one section or scenario of the plan, then a fresh one takes the next. Every screenshot and page text stays in the subagent's context, so one subagent for a whole plan gets slower with every call. The main session hands the next subagent what it needs from the previous one: the run label and the ids of the records it created.

## Choosing the tool

The owner chooses the mode before the run: the main session asks one question with two options, **Watched** and **Unattended**, in the profile's language. When the request already names the mode ("test it without me", "I want to watch"), the main session goes with it and asks nothing.

**Watched (Chrome).** Claude in Chrome runs in a new tab of the owner's own browser and profile; the owner watches live and can stop the run. The owner signs in to the environment before the run; the agent never types the password. It needs the Claude in Chrome extension in Chrome, Edge or another Chromium browser, and Claude Code signed in with a Claude plan through `/login`: with an API key or a cloud provider it stays off. A session turns it on with `claude --chrome` or `/chrome` (details: `https://code.claude.com/docs/en/chrome`).

**Unattended (headless).** Playwright MCP in headless mode signs in by itself and leaves the owner's Chrome free. A plan with several sections runs one subagent per section, in parallel when there is one registered server per run (see "Headless setup"); with one server they run one after another.

A session that cannot use Claude in Chrome (API key, cloud provider, no browser) runs Unattended without asking. Both modes handle downloads. The measured cost of each mode is in the project doc the profile's `Browser testing` field names.

The run record names the mode and the tool used.

## Before the first action

1. **Check the address.** Open the environment and read the address after all redirects. It must be one of the addresses the profile allows; anything else, production above all, ends the run before signing in. A banner such as "test app" is no evidence either way: it is usually a deployment setting and may be off on a real test environment.
2. **Sign in.** Chrome: the session is already open; a login page means the agent stops and reports "not signed in". Headless: the account name is typed as text, and the password field gets the secret's key name (see "Headless setup"); the executed code then shows `process.env['<KEY>']`. Code showing anything else in its place ends the run, and the agent reports it without repeating the value.

## During the run

- Every action the profile allows on a test environment is in scope; the profile names what is left out (for example fiscal receipts).
- Data the run creates carries the run label from the plan in its name, so runs never mix.
- Data a step needs but does not test (a client, a sale to act on, a payment) is created through the application's API from the signed-in page, not through its forms. The address and body are copied once from the request the form sends, unless the project doc already gives them, and replayed with `fetch` and the session's token; the profile says where the token is.
  - Chrome: `read_network_requests` shows the address and method but not the body. Before submitting the form, `javascript_tool` installs a hook that records each request's method, address and body (never its headers) in a page variable, and reads that variable after the submit. A reload drops the hook. The hook below covers `XMLHttpRequest`; wrap `fetch` the same way when the app uses it.

    ```js
    window.__requests = [];
    const open = XMLHttpRequest.prototype.open, send = XMLHttpRequest.prototype.send;
    XMLHttpRequest.prototype.open = function (method, url) { this.__r = { method, url: String(url) }; return open.apply(this, arguments); };
    XMLHttpRequest.prototype.send = function (body) { if (this.__r) window.__requests.push({ ...this.__r, body: typeof body === 'string' ? body : null }); return send.apply(this, arguments); };
    'hook set';
    ```

  - Headless: the address from `browser_network_requests` and the body from `browser_network_request` with `part: "request-body"`, never the full details, which carry the `Authorization` header, and never with `filename`, which writes into the working folder. The forms are used for the steps under test, and for every action the front end completes itself, such as a fiscal receipt it sends before calling the API.
- A step that cannot be done (the control is missing, the screen does not load) is recorded as not run, with the reason, and the run moves on. Two failed attempts at the same step end the run with a report.
- A downloaded file is checked by reading the file, never by its name. Chrome saves it to the owner's download folder; headless, the click's response lists it under `Events` ("Downloaded file … to …") and the file lands in the server's `--output-dir`, under a name with spaces and punctuation replaced by `-`.

## Working with the page (Chrome)

Most of a slow run is repeated clicks and screenshots, not the browser. Keep every call doing work:

- **Steady layout.** When the profile names an element that shifts the layout on every load (a notice banner), hide it before the first click: `javascript_tool` appends a `<style>` that sets it to `display: none`. A reload drops the style, so it goes in again after each one.
- **Click by reference.** Find the control with `find` or `read_page` and click its ref. A coordinate click takes its coordinates from a screenshot made right before it; `getBoundingClientRect` coordinates do not match the screenshot's.
- **Batch a form.** The fields of one form and its button go into one `browser_batch`, followed by one check.
- **API calls.** One `javascript_tool` call reads the session token from where the profile says and runs the `fetch` in the same function; it returns the response fields the next step needs, never the token. Returning the token itself is refused (`[BLOCKED: Sensitive key]`).
- **Check by text.** An outcome is read with `get_page_text`, or with `javascript_tool` reading the table rows or the field values. A screenshot is for orienting on a new screen and for evidence a criterion asks for.
- `javascript_tool` refuses to read a page whose address has a query string (`[BLOCKED: Cookie/query string data]`); `get_page_text` reads it.
- Overlay dropdowns: open the list by its ref, click the option with the exact text, then read the selected value as text. A list that closed or did not open is opened again. The profile may give a script for its component library.
- Formatted number inputs: click the field, `ctrl+a`, then type; without selecting first the typing appends to the old value.

## Headless setup

Once per machine, by the owner, since it changes the agent's global configuration:

```powershell
claude mcp add playwright -s user -- npx -y @playwright/mcp@latest --headless --isolated --secrets "<secrets file>" --output-dir "<output folder>"
```

- `--secrets`: a dotenv file outside every repository, one line per secret (`<KEY>=<value>`). Typing exactly the key name into a field makes the server substitute the value, and the server masks every occurrence of the value in its responses. Keep account names out of it: masking hides each occurrence on the page, so a common word vanishes from every snapshot.
- `--output-dir`: snapshots and screenshots saved without an explicit name go here. Without it they land in the session's working folder, which is often a repository.
- `--isolated`: no cookies survive between sessions, so each run signs in.
- `--config`: a JSON file for browser options. An app served over `https` that calls a service over `http` (a fiscal device, a sandbox) is blocked headless as mixed content: the console shows "Mixed Content" and the action fails without a message. `{"browser":{"launchOptions":{"args":["--allow-running-insecure-content"]}}}` lets the call through, like the site setting "Insecure content" in the owner's Chrome.
- The server runs sandboxed and cannot read environment variables: the secrets file is the only way to hand it a password.
- The server loads when the agent starts: after registering it or editing the secrets file, restart the session.
- One server drives one page: its tools act on the current tab and take no tab argument, and all subagents of a session share the server. Parallel runs need one registration per run (`playwright-1`, `playwright-2`, …, each with its own `--output-dir`), and each subagent is told which server's tools to use.

## Working with the page (headless)

Every snapshot read and every call stays in the subagent's context, so the same shortcuts as in Chrome apply:

- **API calls.** One `browser_evaluate` reads the session token from where the profile says and runs the `fetch` in the same function; it returns the response fields the next step needs, never the token.
- **Fill a form at once.** All text fields of a form go into one `browser_fill_form`.
- **Check by text.** An outcome is read with `browser_evaluate` returning the message or the row as text (`innerText`), not by reading the snapshot file.
- **Steps not under test in one piece.** A group of steps that only prepares the tested one (open, fill, save, read the message) runs as one `browser_run_code_unsafe`, which returns only what the next step needs, such as an id and the message. The piece keeps each record's id as soon as it is saved and returns `{ ids, error }` from a `try`/`catch` instead of throwing, so a failure halfway still hands back what was created; the report names those ids, and the same piece is not run again with the same data.
- After an action the server returns the executed code and the path of a snapshot file. Read the lines you need from that file with grep (`option`, `button "<label>"`, the field label); request the full snapshot only to orient on a new screen.
- Call `browser_snapshot` and `browser_take_screenshot` without `filename`: a relative name resolves against the working folder, not the output folder.
- Overlay dropdowns (component libraries such as PrimeNG or Angular Material): click the dropdown's trigger, grep the snapshot for the `option` and click its ref. `browser_fill_form` with type `combobox` targets native selects only. When the list is only an input and not under test, one `browser_evaluate` opens it and clicks the option with the exact text; the profile may give the selector for its component library.
- Formatted number inputs: click the field, press `Control+a`, then `browser_type` with `slowly: true`. `fill` skips the key events the component validates on, so its message stays stale; typing without selecting first appends to the old value.

## Report

To the main session, in the profile's language:

- the address after redirects and how the session was signed in (never the password);
- each step: done, failed or not run, with the on-screen text or list value it was judged by;
- every step that needed a second attempt, and why;
- ids of the records the run created;
- the run's duration and number of tool calls, so a slow run shows up;
- anything the tool struggled with, so the plan or this skill can be corrected.
