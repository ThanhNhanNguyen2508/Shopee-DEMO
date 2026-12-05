# Repeat of O5-PAYMENT-RB (2026-12-05)
First attempt: session B threw 51429 "No observed competing lock: repeat race" (B started after A had already released the lock; sqlcmd was reached through a docker-exec wrapper, which adds start-up delay). B made no change and A rolled back by design.
Repeat (same Race database, same generated scripts from race_cases.case('PAYMENT', True)): A done, B observed the overlap and was accepted after A's rollback, final-state verification printed O5-RACE-VERIFIED. The repeat's setup step reported 50120 only because the fixture SKU already existed from the first attempt.
Invariant audit on the Race database after the repeat: PASS.
