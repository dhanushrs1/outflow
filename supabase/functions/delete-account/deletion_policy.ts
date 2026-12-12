export type CheckedClaims = {
  sub?: unknown;
  amr?: { method?: unknown; timestamp?: unknown }[];
};

// Only pass claims from a token that the server has already verified.
// Refreshed JWT iat is deliberately not used as proof of recent sign-in.
export function hasRecentGoogleAuthentication(
  claims: CheckedClaims,
  userId: string,
  provider: unknown,
  nowSeconds: number,
): boolean {
  if (claims.sub !== userId || provider !== "google" || !Array.isArray(claims.amr)) return false;
  return claims.amr.some((entry) =>
    entry.method === "oauth" && typeof entry.timestamp === "number" &&
    Number.isFinite(entry.timestamp) && entry.timestamp <= nowSeconds + 30 &&
    nowSeconds - entry.timestamp <= 300
  );
}
