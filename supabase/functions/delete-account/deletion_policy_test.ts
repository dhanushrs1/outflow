import { hasRecentGoogleAuthentication } from "./deletion_policy.ts";

function check(value: boolean, expected: boolean) {
  if (value !== expected) throw new Error(`Expected ${expected}, received ${value}`);
}
Deno.test("requires matching identity, Google, and recent OAuth authentication", () => {
  check(hasRecentGoogleAuthentication({ sub: "alice", amr: [{ method: "oauth", timestamp: 990 }] }, "alice", "google", 1000), true);
  check(hasRecentGoogleAuthentication({ sub: "bob", amr: [{ method: "oauth", timestamp: 990 }] }, "alice", "google", 1000), false);
  check(hasRecentGoogleAuthentication({ sub: "alice", amr: [{ method: "oauth", timestamp: 990 }] }, "alice", "email", 1000), false);
  check(hasRecentGoogleAuthentication({ sub: "alice", amr: [{ method: "oauth", timestamp: 600 }] }, "alice", "google", 1000), false);
  check(hasRecentGoogleAuthentication({ sub: "alice", amr: [{ method: "token_refresh", timestamp: 999 }] }, "alice", "google", 1000), false);
  check(hasRecentGoogleAuthentication({ sub: "alice", amr: [{ method: "oauth", timestamp: 2000 }] }, "alice", "google", 1000), false);
  check(hasRecentGoogleAuthentication({ sub: "alice" }, "alice", "google", 1000), false);
});
