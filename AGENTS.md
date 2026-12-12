# Agent Instructions

## Page Rendering Convention

- Interactive HTML pages do not get per-action ERB templates by default.
- For a new page, add the route and controller action, set `@props` in the controller, and rely on `ApplicationController#default_render` to mount the React page automatically.
- Treat `GET` HTML routes as page-entry routes. They should render page state and hand off to a matching React page component.
- When controller props or JSON responses serialize Active Record models, prefer Blueprinter classes in `app/blueprints` over inline `map`/hash shaping in the controller.
- Treat writes and other non-page interactions as API work. `POST`, `PATCH`, `PUT`, and `DELETE` requests should usually go through the `/api/v1/...` endpoints and the shared `app/javascript/hooks/useApiRequest.ts` helper.
- For React UI, prefer existing shadcn primitives from `app/javascript/components/ui` and make liberal use of them before introducing bespoke wrappers or hand-rolled controls.
- The page component must live at `app/javascript/pages/<controller_path>/<action_name>.tsx`.
- Page modules must have a default export because `app/javascript/turbo-mount.js` registers pages by file path and mounts the default export.
- Do not add `app/views/<controller>/<action>.html.erb` unless you intentionally want to opt out of the React-page convention. If both an ERB template and a matching page component exist, the ERB template wins.
- Shared chrome belongs in layout-level mounts such as `app/views/layouts/application.html.erb`. Page-specific UI belongs in the React page component.
- ERB is still valid for shared layout/shell concerns and non-page views such as `app/views/layouts/application.html.erb`, `app/views/shared/page_fallback.html.erb`, mailers, and PWA assets.

## Source Of Truth

- `app/controllers/application_controller.rb` handles the implicit fallback from controller/action to `app/javascript/pages/...`.
- `app/blueprints/**/*.rb` is the default serialization layer for controller props and API payloads derived from models.
- `app/javascript/turbo-mount.js` eagerly registers `app/javascript/pages/**/*.tsx` and `app/javascript/components/**/*.tsx`.
- `app/javascript/hooks/useApiRequest.ts` is the default client helper for JSON mutations against `/api/v1/...`.
- `test/integration/implicit_page_fallback_test.rb` exercises the fallback behavior, including the rule that an explicit ERB template takes precedence.

## Writing Voice

- Match the existing `content/blog/*.md` voice: direct, concrete, slightly opinionated, and grounded in the actual business or operational problem.
- Do not use phrases like "the idea was simple" / "X was simple" / "the execution was not simple." That framing does not match the house voice.
- Avoid generic startup-demo language when a sharper, more specific description of the system, audience, or operational constraint is available.

## Production deployment

- Use GitHub-hosted Actions for tests and image builds, not the production server. Never deploy without approval. Verify the full main commit, passing CI and private GHCR digest first.
- Use Kamal 2.10.1 from the personal space on Love. Unlock `DENTA_CO_MARKETING_DEPLOYMENT`. Keep only environment references in `.kamal/secrets`; never print secrets or `kamal config`, enable shell tracing, or pass tokens in command arguments. The SSH key is a file, not an environment variable.
- Use the pinned `apps@127.0.0.1:22222` endpoint with a short-lived SSH agent. Check the rootless context, pull via `docker login --password-stdin` with a temporary private Docker config under `/run/user/2003` and the rootless socket, then verify the digest before `kamal app boot --version FULL_SHA`. Do not build on Love or prune the shared daemon.
- The rootless `denta_co_marketing_storage` volume holds live SQLite databases and uploads. Never replace it with the pre-migration system Docker volume. Check migration compatibility before rollback and allow enough memory for overlapping Rails containers.
- Verify `kamal app details`, the three HTTPS `/up` endpoints and rendered public pages externally. Love itself cannot use public-IP forwarding. Do not restart the shared proxy or other applications.
