# Backend developer prompt

Implement and verify rejection-reason persistence and retrieval for Seeker job requests. The Flutter workspace contains client code only. Confirm the actual database tables, keys, and existing API serialization in the backend repository before making a migration.

## Employer write

The existing authenticated endpoint `POST /employer/user-requirements/{id}/status` receives `{"action":"reject","reason":"<employer-entered text>"}`. Use the same job request ID used by the Seeker detail route. Resolve it to the authorized request and existing employer decision before applying the update.

- Validate and trim the reason, preserving internal newlines. Treat blank input according to the existing reject validation contract.
- Store the reason with the rejection decision in the same transaction as the status change. Reuse the existing reason column or add a nullable text column named `rejection_reason` to the table that owns that decision. If decisions are employer-specific, persist on the employer-to-request decision record keyed by the request and employer IDs. Keep legacy records without a reason nullable.
- Leave shortlist, hire, and other existing transitions intact.

## Seeker reads

Return the effective status and the same request's rejection reason from authenticated `GET /user-job-requirements/{id}`. Scope the lookup to the authenticated Seeker who owns the request and serialize the reason from the employer decision that produced the displayed rejected status. Preserve the existing response envelope and fields.

- In the requirement object, include `id`, effective `status` such as `"rejected"`, and `rejection_reason` as a string or JSON null. For a rejected legacy record without a reason, return null. For other statuses, omit the reason or return null.
- Keep the existing `GET /user-job-requirements` list consistent with the effective status in detail. The Seeker must see the updated status on refresh.
- Add integration coverage for two distinct request IDs and reasons, a rejected legacy request without a reason, pending, shortlisted, and hired requests, and a Seeker attempting to read a request owned by someone else. Verify the submitted multiline text is returned after a fresh read.
