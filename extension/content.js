(() => {
  "use strict";

  const SUBMIT_RESET_DELAY_MS = globalThis.KIOSK_RESET_SETTINGS.submitResetDelayMs;
  const IDLE_RESET_MS = globalThis.KIOSK_RESET_SETTINGS.idleResetMs;

  const ACTIVITY_EVENTS = [
    "pointerdown",
    "pointermove",
    "touchstart",
    "touchmove",
    "keydown",
    "input",
    "change",
    "focusin",
    "scroll",
    "wheel"
  ];

  let resetScheduled = false;
  let suppressBeforeUnload = false;
  let idleTimer = null;
  let lastActivity = Date.now();

  window.addEventListener("beforeunload", (event) => {
    if (suppressBeforeUnload) {
      // Let the extension's automatic reset proceed without a site unload
      // confirmation. Ordinary page exits keep Chromium's normal behavior.
      event.stopImmediatePropagation();
    }
  }, true);

  function hideFormFooter() {
    // Hide Google Forms branding, attribution, and related footer notices.
    // Google changes these class names occasionally, so include semantic
    // footer selectors and the stable footer-class name fragments together.
    const footerElements = document.querySelectorAll(
      'footer, [role="contentinfo"], [class*="Footer"], [class*="footer"], ' +
      '[class*="FeedbackButton"], [class*="FooterImage"], ' +
      '.freebirdFormviewerViewFooterImageContainer, ' +
      'img[alt*="Google" i], svg[aria-label*="Google" i], ' +
      '[role="img"][aria-label*="Google" i], ' +
      '[aria-label="Google Forms" i], [title="Google Forms" i], ' +
      '[aria-label*="help" i], [title*="help" i]'
    );

    for (const element of footerElements) {
      element.style.setProperty("display", "none", "important");
    }

    const footerText = [
      /never submit passwords through google forms/i,
      /this form was created inside of/i,
      /this content is neither created nor endorsed by google/i,
      /does this form look suspicious/i,
      /^report(?: abuse)?$/i,
      /^google forms$/i,
      /^forms$/i
    ];
    const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    let textNode;
    while ((textNode = walker.nextNode())) {
      const text = (textNode.nodeValue || "").replace(/\s+/g, " ").trim();
      if (!text) continue;

      const match = footerText.find((pattern) => pattern.test(text));
      if (!match) continue;

      const parent = textNode.parentElement;
      if (
        parent &&
        ["SPAN", "P", "A"].includes(parent.tagName) &&
        !parent.querySelector("button, input, select, textarea")
      ) {
        parent.style.setProperty("display", "none", "important");
      } else {
        // For text directly inside a larger layout element, clear only that
        // text node so the surrounding form layout and controls remain intact.
        textNode.nodeValue = "";
      }
    }
  }

  function blankFormUrl() {
    const url = new URL(window.location.href);
    const match = url.pathname.match(
      /^(.*\/forms\/d(?:\/[ed])?\/[^/]+)\/(?:viewform|formResponse)\/?$/
    );

    if (!match) return null;
    return `${url.origin}${match[1]}/viewform`;
  }

  function isFinalSubmissionConfirmation() {
    const currentBlankUrl = blankFormUrl();
    if (!currentBlankUrl || !/\/formResponse\/?$/.test(window.location.pathname)) {
      return false;
    }

    const blank = new URL(currentBlankUrl);

    // Google Forms also uses /formResponse for intermediate Next-section
    // submissions. A link back to this same form's clean viewform URL is the
    // language-independent signal that the response was completed.
    for (const link of document.querySelectorAll("a[href]")) {
      try {
        const href = new URL(link.href, window.location.href);
        if (href.origin === blank.origin && href.pathname === blank.pathname) {
          return true;
        }
      } catch (_) {}
    }

    return false;
  }

  function clearIdleTimer() {
    if (idleTimer !== null) {
      window.clearTimeout(idleTimer);
      idleTimer = null;
    }
  }

  function navigateToBlankForm(delayMs = 0) {
    if (resetScheduled) return;

    const target = blankFormUrl();
    if (!target) return;

    resetScheduled = true;
    clearIdleTimer();

    window.setTimeout(() => {
      // The form can use /formResponse for its Next action. Recheck the
      // confirmation link after the brief delay before resetting a response.
      if (delayMs > 0 && !isFinalSubmissionConfirmation()) {
        resetScheduled = false;
        scheduleIdleCheck();
        return;
      }

      suppressBeforeUnload = true;
      window.location.replace(target);
    }, delayMs);
  }

  function checkSubmission() {
    hideFormFooter();
    if (isFinalSubmissionConfirmation()) {
      navigateToBlankForm(SUBMIT_RESET_DELAY_MS);
    }
  }

  function scheduleIdleCheck() {
    if (resetScheduled) return;
    clearIdleTimer();

    const elapsed = Date.now() - lastActivity;
    const remaining = Math.max(0, IDLE_RESET_MS - elapsed);

    idleTimer = window.setTimeout(() => {
      idleTimer = null;
      if (resetScheduled) return;

      // Recheck the timestamp so a queued timer can never reset a form after
      // more recent interaction has already extended the session.
      if (Date.now() - lastActivity >= IDLE_RESET_MS) {
        navigateToBlankForm();
      } else {
        scheduleIdleCheck();
      }
    }, remaining);
  }

  function markActivity(event) {
    if (event && !event.isTrusted) return;
    lastActivity = Date.now();
    scheduleIdleCheck();
  }

  for (const eventName of ACTIVITY_EVENTS) {
    window.addEventListener(eventName, markActivity, {
      capture: true,
      passive: true
    });
  }

  const observer = new MutationObserver(checkSubmission);

  function start() {
    hideFormFooter();
    checkSubmission();
    scheduleIdleCheck();

    if (document.documentElement) {
      observer.observe(document.documentElement, {
        childList: true,
        subtree: true
      });
    }
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", start, { once: true });
  } else {
    start();
  }
})();
