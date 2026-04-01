import { FormEvent, useEffect, useId, useRef, useState } from "react";
import { useApiRequest } from "@/hooks/useApiRequest";
import { useToast } from "@/hooks/useToast";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";

let turnstileScriptPromise: Promise<void> | null = null;

function loadTurnstileScript(): Promise<void> {
  if (window.turnstile) {
    return Promise.resolve();
  }

  if (turnstileScriptPromise) {
    return turnstileScriptPromise;
  }

  turnstileScriptPromise = new Promise((resolve, reject) => {
    const existingScript = document.querySelector<HTMLScriptElement>(
      'script[data-turnstile-script="true"]',
    );

    if (existingScript) {
      existingScript.addEventListener("load", () => resolve(), { once: true });
      existingScript.addEventListener(
        "error",
        () => reject(new Error("Failed to load Turnstile.")),
        { once: true },
      );
      return;
    }

    const script = document.createElement("script");
    script.src = "https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit";
    script.async = true;
    script.defer = true;
    script.dataset.turnstileScript = "true";
    script.addEventListener("load", () => resolve(), { once: true });
    script.addEventListener(
      "error",
      () => reject(new Error("Failed to load Turnstile.")),
      { once: true },
    );
    document.head.appendChild(script);
  });

  return turnstileScriptPromise;
}

type BlogSubscribeFormProps = {
  createPath: string;
  turnstileSiteKey?: string | null;
  title?: string;
  description?: string;
  submitLabel?: string;
};

export function BlogSubscribeForm({
  createPath,
  turnstileSiteKey,
  title = "Subscribe for blog updates",
  description = "Get notified when a new Denta blog post goes live.",
  submitLabel = "Subscribe",
}: BlogSubscribeFormProps) {
  const emailId = useId();
  const toast = useToast();
  const widgetContainerRef = useRef<HTMLDivElement | null>(null);
  const widgetIdRef = useRef<string | null>(null);
  const [emailAddress, setEmailAddress] = useState("");
  const [turnstileToken, setTurnstileToken] = useState("");
  const [turnstileReady, setTurnstileReady] = useState(false);
  const { loading, getBaseErrors, getFieldError, clearErrors, makeRequest } =
    useApiRequest<{ message: string }>({
      onSuccess: payload => {
        toast.success(
          payload?.message ||
            "Thanks. If that address can receive messages, we will email next steps shortly.",
        );
        setEmailAddress("");
        setTurnstileToken("");

        if (widgetIdRef.current && window.turnstile) {
          window.turnstile.reset(widgetIdRef.current);
        }
      },
      onError: (message, errors) => {
        if (!errors) {
          toast.error(message);
        }
      },
    });

  useEffect(() => {
    let cancelled = false;

    if (!turnstileSiteKey || !widgetContainerRef.current || widgetIdRef.current) {
      return;
    }

    loadTurnstileScript()
      .then(() => {
        if (cancelled || !widgetContainerRef.current || !window.turnstile) {
          return;
        }

        widgetIdRef.current = window.turnstile.render(widgetContainerRef.current, {
          sitekey: turnstileSiteKey,
          appearance: "interaction-only",
          callback: token => {
            setTurnstileToken(token);
            setTurnstileReady(true);
          },
          "expired-callback": () => {
            setTurnstileToken("");
            setTurnstileReady(false);
          },
          "error-callback": () => {
            setTurnstileToken("");
            setTurnstileReady(false);
          },
        });
      })
      .catch(() => {
        if (!cancelled) {
          setTurnstileReady(false);
        }
      });

    return () => {
      cancelled = true;

      if (widgetIdRef.current && window.turnstile) {
        window.turnstile.remove(widgetIdRef.current);
        widgetIdRef.current = null;
      }
    };
  }, [turnstileSiteKey]);

  const onSubmit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    clearErrors();

    if (!event.currentTarget.reportValidity()) {
      return;
    }

    if (!turnstileToken) {
      toast.error("Please complete the verification challenge.");
      return;
    }

    await makeRequest("POST", createPath, {
      email_address: emailAddress,
      turnstile_token: turnstileToken,
    });
  };

  return (
    <section className="rounded-2xl border border-border/70 bg-card/90 p-6 shadow-sm">
      <div className="space-y-2">
        <h2 className="text-xl font-semibold tracking-tight text-foreground">{title}</h2>
        <p className="text-sm leading-6 text-muted-foreground">{description}</p>
      </div>

      <form className="mt-5 space-y-4" onSubmit={onSubmit}>
        {getBaseErrors().length > 0 ? (
          <div className="rounded-lg border border-destructive/20 bg-destructive/10 px-3 py-2 text-sm text-destructive">
            {getBaseErrors().join(" ")}
          </div>
        ) : null}

        <div className="space-y-2">
          <label htmlFor={emailId} className="text-sm font-medium text-foreground">
            Email address
          </label>
          <Input
            id={emailId}
            type="email"
            autoComplete="email"
            required
            value={emailAddress}
            onChange={event => setEmailAddress(event.target.value)}
            aria-invalid={getFieldError("email_address") ? true : undefined}
          />
          {getFieldError("email_address") ? (
            <p className="text-sm text-destructive">{getFieldError("email_address")}</p>
          ) : null}
        </div>

        <div className="space-y-2">
          <div ref={widgetContainerRef} />
          {!turnstileSiteKey ? (
            <p className="text-sm text-muted-foreground">
              Turnstile is not configured yet for this environment.
            </p>
          ) : null}
        </div>

        <Button
          type="submit"
          size="lg"
          className="w-full"
          disabled={loading || !turnstileSiteKey || !turnstileToken || !turnstileReady}
        >
          {loading ? "Submitting..." : submitLabel}
        </Button>
      </form>
    </section>
  );
}

export default BlogSubscribeForm;
