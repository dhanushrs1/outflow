# Database acceptance tests

These tests require an actual disposable Supabase PostgreSQL database with the
migration applied. They have **not been executed locally**: there is no configured
backend and Docker's daemon is unavailable. Dart mock tests do not prove RLS.

Run `security.sql` as database administrator through SQL Editor or an existing
`psql` installation (`psql <connection-options> -v ON_ERROR_STOP=1 -f supabase/tests/security.sql`).
Use interactive password entry or your normal secure connection manager; never
put database credentials in the Flutter launch JSON. The script uses synthetic
users, switches database roles and JWT subject settings, checks expected SQLSTATEs,
and rolls everything back. Any exception means failure. After a SQL Editor
failure, issue `ROLLBACK` before another attempt. The script also verifies caller
roles cannot TRUNCATE tables or invoke the private locking helper.

For simultaneous requests, use two independent database sessions:

1. Run `concurrency_setup.sql` once as administrator in a disposable project.
2. Start `concurrency_expense.sql` in session A. During its ten-second sleep,
   start `concurrency_zero.sql` in session B. B must wait, then fail with 23514
   after A commits. Roll back B if its client leaves the transaction open.
3. Run `concurrency_assert_cleanup.sql` as administrator. It verifies the
   expense committed and that no expense/zero overlap exists, then deletes the
   synthetic user and all cascading fixtures.
4. Repeat with reverse order: in session A replace the save call with
   `outflow_set_zero_day(current_date - 5,false,0)`, retaining the sleep and commit.
   In session B replace the zero call with the original expense save call. Both
   should commit; the marker must disappear. Run the same assertion/cleanup.
5. Repeat each ordering with `BEGIN ISOLATION LEVEL REPEATABLE READ` in both
   sessions. A conflicting transaction may fail with 40001 (or 40P01 if competing
   row locks deadlock); it must never commit contradictory states. Refresh/retry
   the failed operation in a new transaction with the same expense UUID, then
   run assertions. The invariant must hold before any retry too: run the join
   check from the cleanup script before the retry when checking this case.
6. Repeat using direct INSERTs into each public financial table as `authenticated`
   instead of RPCs; triggers must protect that path too. Never test writes only
   as the administrator, because that bypasses RLS.

Use distinct test IDs if running these tests concurrently with another tester.
Do not infer production acceptance from a single session's sequential test.
