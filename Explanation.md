# Bug Explanation

## What was the bug?

The issue was in the `HttpClient.request` method. It didn’t properly handle situations where `oauth2Token` was stored as a plain object instead of an `OAuth2Token` class instance. This commonly happens when a token is mostly from somewhere like application state, a cache, or local storage. In those cases, the token might look like this:

```
{ accessToken: "...", expiresAt: ... }
```

Even though the object contains valid token data, it isn’t technically an instance of `OAuth2Token`. The problem was that the code only refreshed the token and only added the `Authorization` header if the token was an `instanceof OAuth2Token`.

Because of that, plain object tokens were ignored. They weren’t refreshed when they should have been, and they also weren’t added to the request headers.

---

## Why did it happen?

The problem came from the condition that was used to decide whether the token needed to be refreshed:

```
!this.oauth2Token || (this.oauth2Token instanceof OAuth2Token && this.oauth2Token.expired)
```
This logic handled two situations correctly:
1. When there was no token at all
2. When the token was an `OAuth2Token` instance but had expired

but it failed to handle another realistic case: when the token was a plain object. In this situation:
- The object existed, so `!this.oauth2Token` evaluated to `false`
- It was not an instance of `OAuth2Token`
- Because of that, the refresh logic never ran

On top of that, the code that adds the `Authorization` header also checked for `instanceof OAuth2Token`. Since the stored token was just a regular object, the header was never attached to the request.
---
## Why does the fix solve the problem?

The fix introduces a clearer check called `isTokenValid`. Instead of loosely checking a few scenarios, the code now treats a token as valid only if it is a non-expired `OAuth2Token` instance. If the token is anything else, the system refreshes it. That includes cases where:

- The token is missing
- The token is a plain object loaded from storage
- The token is an `OAuth2Token` instance but has already expired

When `refreshOAuth2` runs, it replaces the current token with a new `OAuth2Token` instance. Once that happens, the existing `instanceof OAuth2Token` check works as expected, and the `Authorization` header gets added correctly.
---

## What’s one realistic edge case the tests still don’t cover?

In the current implementation, `refreshOAuth2` always succeeds and generates a token that stays valid for a very long time (`10 ** 10` seconds).

Because of this, the tests don’t cover scenarios where:

- The token refresh request fails (for example, due to a network issue), or  
- The server returns a token that is already expired

Both of these situations could realistically happen in production, but they aren’t currently tested.