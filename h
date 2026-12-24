[33mcommit 27463272f287360f6af1195ee258d79b18ace0e9[m[33m ([m[1;36mHEAD[m[33m -> [m[1;32mlocal/wip-app-2026-12-24[m[33m, [m[1;31morigin/local/wip-app-2026-12-24[m[33m)[m
Author: snigdho48 <www.atik48@gmail.com>
Date:   Thu Dec 24 17:07:52 2026 +0600

    feat: add member invites and expired package home state
    
    Owners can invite workspace members from Packages, and the home tab sends expired workspaces to package selection.
    
    Co-authored-by: Grok Build <cursoragent@cursor.com>

[33mcommit 14c0c03881dedb2401d437901d5b05757bff81ea[m
Author: snigdho48 <www.atik48@gmail.com>
Date:   Thu Dec 24 16:39:40 2026 +0600

    fix: tighten package pairing, quotes, and pending payment UI
    
    Pairing now lists only purchased features, quote totals ignore stale responses, and paid packages stay pending until staff confirms payment.
    
    Co-authored-by: Grok Build <cursoragent@cursor.com>

[33mcommit 00393b0243f093d249f878e34e72b9878c30cb0a[m
Author: snigdho48 <www.atik48@gmail.com>
Date:   Thu Dec 24 15:27:29 2026 +0600

    feat: add monthly package wizard with seats and paid features
    
    Let a workspace pick a package, paid features, and monitored seats, then restrict pairing consent to the purchased feature set.
    
    Co-authored-by: Grok Build <cursoragent@cursor.com>

[33mcommit 8970fcd41bb9dc891b22fca0ca28b557cb1ffe0f[m[33m ([m[1;32mmaster[m[33m)[m
Author: snigdho48 <www.atik48@gmail.com>
Date:   Thu Dec 24 13:21:20 2026 +0600

    feat: web Google sign-in, offline event queue, and UI polish
    
    Add web auth buttons, queue event uploads, and tighten pairing, permissions, and live-screen flows. Keep launcher visibility unchanged.
    
    Co-authored-by: Grok Build <cursoragent@cursor.com>

[33mcommit 59b51b32305bf2ae880b6a43fba003ea854a7872[m
Author: snigdho48 <www.atik48@gmail.com>
Date:   Tue Oct 27 16:18:22 2026 +0600

    Fix live-screen QA findings: in-app consent + local screen-scope check (H1), iOS broadcast-driven active state (M1), screen.signal relay nesting (M3), deny/end on start failure (M4), screen scope in consent test (M5)

[33mcommit 837bd2298ce971016fa450bfc74057b91a7a2935[m
Author: snigdho48 <www.atik48@gmail.com>
Date:   Tue Oct 27 15:20:37 2026 +0600

    Sanitize key.properties.example and stop tracking .cursor/

[33mcommit ff052f2f6d5ccd954a0971c10de1b27fbeb51b90[m
Author: snigdho48 <www.atik48@gmail.com>
Date:   Tue Oct 27 15:01:20 2026 +0600

    Initial commit: Spy Love Flutter app
