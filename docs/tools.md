# Tool reference

The full surface of the Schedule & Chill MCP server, generated from the running server so
it cannot drift from what the tools actually accept.

Endpoint: `https://schedulenchill.com/mcp-oauth` (OAuth 2.1) or `https://schedulenchill.com/mcp`
(bearer token). Both expose everything below.

Parameter schemas are delivered by the protocol itself — your client shows them when it
lists the tools. What follows is the intent of each tool and the traps worth knowing before
you call it.

---

# Tools

## `schedule_post`

Create a post for one or more connected social accounts.

TIMING IS REQUIRED. Pass `when` — it has no default, because publishing is
irreversible and is never assumed:
```text
  • "draft"     — save it, publish nothing. No job is queued. Use this when
                  the human has not explicitly asked to publish, and when the
                  monthly post limit is reached (drafts are exempt).
  • "now"       — publish IMMEDIATELY and irreversibly. Only on an explicit
                  instruction to post now.
  • "next_slot" — the next open slot in the posting schedule (the brand's own
                  slots when every target is in one brand that has them),
                  resolved server-side at call time (so parallel calls never collide).
                  Call get_queue_slots first if you want to show the human
                  the actual times.
  • an ISO-8601 timestamp — must be in the future. With an offset or Z
    ("2026-08-12T15:00:00+06:00", "2026-08-12T09:00:00Z") it is that exact
    instant. WITHOUT one ("2026-08-12T15:00") it is read in the brand's
    time zone when every target is in one brand with its own zone, else
    in the user's profile time zone (`timezone` and `timezone_source` in
    the reply); a user with no time zone set gets UTC and a warning.
    Include the offset to be exact.
```

The reply echoes the resolved time: `scheduled_at_utc`, `scheduled_at_local`
(ISO-8601 with the local offset), `timezone` and `timezone_source`. Relay
the local time to the human so a wrong zone is caught before the post goes out.

Target accounts with EXACTLY ONE of: account_ids (explicit), group_ids (a
whole brand, also called a channel group), or platforms (a platform slug such as linkedin,
youtube, tiktok, instagram, facebook, bluesky, mastodon or x — call get_accounts for the ones
this account can post to). `platforms` resolves to ALL active
accounts on that platform and errors when a platform has more than one, so
pass account_ids to disambiguate.

Optionally attach media from the library with media_ids: the media id, or
the storage id or link of a file already in the library.

`scheduled_at_local` is in `timezone`: the brand's zone when every target
channel is in one brand with its own zone (`timezone_source` "brand"),
else the user's. Give the human times in that zone.

LINKEDIN PAGES WAIT FOR THE HUMAN'S OK. A post to a LinkedIn Page
(platform linkedin_page) made here does NOT publish until the human
approves it in Schedule & Chill, even with when="now": LinkedIn asks that
a person approves each Page post a tool makes. The reply's
`owner_approval` block lists the waiting channels with an `approve_url`
and a `message`: relay both to the human. Once approved, the post goes
out at its time, or right away if that time has passed. Each channel's
`owner_approval` is `waiting`, `approved` or `not_required`. A personal
LinkedIn profile and every other platform publish as usual.

DEPRECATED: the old `scheduled_at` parameter still works for one release and
is equivalent to passing the same timestamp in `when`. It is ignored when
`when` is also given. Omitting BOTH is an error — it no longer publishes.

## `update_post`

Update a draft or scheduled post: content, scheduled_at, target accounts (account_ids, group_ids, or platforms), media, or per-account platform_content/platform_options. Only fields you provide are changed — omitted per-account overrides are preserved. Only draft and scheduled posts can be updated. A scheduled_at without an offset or Z is read in the brand's time zone when every channel of the post is in one brand with its own zone, else the user's profile time zone (UTC if none is set); the reply echoes scheduled_at_utc, scheduled_at_local, timezone and timezone_source. Changing the text, media or settings drops any client approval on the post: `approvals_reset` counts the channels the client must approve again. A time-only change keeps it. A LinkedIn Page channel (linkedin_page) does not publish until the human approves it in Schedule & Chill: an edit to its text, media or settings asks for that OK again, and the reply's `owner_approval` block gives the `approve_url` and a `message` to relay. Each channel's `owner_approval` is `waiting`, `approved` or `not_required`.

## `get_accounts`

List all connected social media accounts and their status. `max_characters` is each account's real caption limit and overrides the platform default in get_capabilities: an X account on a paid tier (Basic, Premium, Premium+) allows 25,000 where the X default is 280. `option_defaults` is what a platform option resolves to on that account when a post leaves it out (a YouTube channel can default to private); it overrides the get_capabilities default. Each account carries its `brand` ({id, name} or null). Channels can be organised into brands (channel groups): see get_groups.

## `get_tiktok_creator_info`

Live TikTok posting options for one connected TikTok account. Call this
BEFORE scheduling any TikTok post — TikTok requires the privacy level to be
chosen from this account's own current options, and rejects a post that uses
anything else.

Returns: `privacy_level_options` (the only values `privacy_level` may take),
which interaction toggles the creator has disabled, `max_video_post_duration_sec`,
and `can_post` (false when the account has hit TikTok's daily post cap —
roughly 15 posts per creator per day, shared across every tool).

Pass the chosen values to schedule_post via `platform_options`.

## `get_youtube_playlists`

The playlists on one connected YouTube channel. Call this before setting the
YouTube `playlist_id` option on schedule_post or update_post, and pass one of
the returned `id` values (they start with "PL").

`playlists_status` says whether this channel can add an upload to a playlist:
- `ready`: it can.
- `reconnect_required`: a human must reconnect the channel once to allow
```text
  playlists; hand them `reconnect_url`.
```
- `unavailable`: playlists are switched off for this account.
The video still publishes when the playlist step cannot run; the post's
channel then carries a `playlist_error` explaining why.

## `get_groups`

List the user's brands (also called channel groups): each brand is a named set of connected channels, such as one client's TikTok and YouTube. Use a brand's id in group_ids on schedule_post or update_post to post to all its channels. When you post to a brand's channels, follow its notes: write in its voice, use its hashtags and language, and give times in its timezone. needs_approval true means the brand's client must approve each post before it publishes: read `approval` on get_post or list_posts. review_url is that client's review link, for the human only: give it to the human to share with the client. Never open, fetch or submit it yourself; anyone with it approves posts as the client.

## `get_capabilities`

Discover what this account can actually post: which platforms are available,
the exact `platform_options` keys and allowed values for each, media rules
(max images/videos, whether media is required) and character limits, plus
upload size limits.

CALL THIS BEFORE sending `platform_options` to schedule_post or update_post.
Unknown or misspelled option keys are SILENTLY DROPPED and the call still
succeeds — so a guessed key does not error, it just publishes with the
platform default (for example a post you meant to restrict goes out public).
Only send keys returned here for that platform.

Returns `platforms.available` (post only to these), `platforms.unavailable`
(with the reason each is blocked), `platform_options` keyed by platform,
`media_rules` keyed by platform, and `limits` for uploads.

## `get_queue_slots`

List the next open slots in the user's posting schedule, so you can show a
human real options ("Tue 9:00 AM or Wed 1:00 PM?") before writing anything.
Read-only: it creates nothing and reserves nothing.

Each slot has an `iso` UTC timestamp (pass it straight to schedule_post's
`when`) and a human `label` in the schedule's own timezone.

SLOTS ARE COMPUTED, NOT RESERVED. They are derived at call time from the
posting schedule minus the minutes already taken by scheduled posts, so the
same slot is returned to every caller until something actually occupies it.
Do not treat a slot as claimed. For a single post prefer `when="next_slot"`,
which resolves the slot server-side at write time — that is what stops a
batch of posts all landing on the same minute.

An empty `slots` list means the user has no posting schedule set up; use an
explicit timestamp or `when="draft"` instead of retrying.

## `list_posts`

List the user's posts, newest-scheduled first. Defaults to `status="scheduled"`
(the upcoming queue); pass `status="draft"` to find posts created with
schedule_post `when="draft"`, or "published", "failed", or "all".
Pass `group_id` (a brand id from get_groups) to list only that brand's posts:
"what is scheduled for client X?".

Each account's `approval` shows client approval for a brand that needs it:
"waiting" or "changes_requested" means that channel is not published yet.

`content_preview` is TRUNCATED to 100 characters and is for display only —
never write it back. Passing it to update_post's `content` REPLACES the
caption and would silently shorten the user's post. Call get_post for the
full content before editing.

## `list_scheduled`

DEPRECATED — use `list_posts` instead. This name will be removed in a future
release, and it can only ever return SCHEDULED posts, so drafts created with
schedule_post `when="draft"` are invisible to it. `list_posts` takes a
`status` filter ("scheduled", "draft", "published", "failed", "all").

Lists upcoming scheduled posts. `content_preview` is TRUNCATED to 100
characters and is for display only — never write it back. Passing it to
update_post's `content` REPLACES the caption and would silently shorten the
user's post. Call get_post for the full content before editing.

## `get_post`

Get a single post by id, including its derived outcome and per-account publish status. Also finds cancelled and deleted posts, reporting them with a deleted_at timestamp — those can be brought back with restore_post. Each channel's `approval` is not_required, waiting, approved or changes_requested: waiting and changes_requested mean the client of its brand has not approved it, so it is not published yet. Each channel's `owner_approval` is not_required, waiting or approved: waiting means a LinkedIn Page channel is not published until the human approves it in Schedule & Chill (the `owner_approval` block gives the `approve_url`). A YouTube channel with a custom thumbnail reports `thumbnail_status` pending, set or failed; failed is a warning on a live video, with the reason and what to do in `thumbnail_error`, and is never a reason to retry the post.

## `cancel_post`

Cancel a scheduled post before it publishes. Only posts in the scheduled state can be cancelled — use delete_post for any other state. This is a soft delete: the post is recoverable with restore_post.

## `publish_now`

Publish an existing draft, scheduled or failed post immediately instead of waiting for its scheduled time. Irreversible once it goes out — confirm with the human first. Returns straight away; publishing happens in the background, so call get_post afterwards to read the per-channel outcome. Channels in a brand that needs client approval are not sent: they are listed in `waiting_for_approval` and publish when the client approves. A LinkedIn Page channel from a post made by an AI tool or the API is not sent either until the human approves it in Schedule & Chill: it is listed in `waiting_for_owner_ok`, and the `owner_approval` block gives the `approve_url` and a `message` to relay. It publishes right after that OK. Tell the human which channels went out and which wait.

## `retry_post`

Retry only the channels that failed on a post, leaving channels that already published untouched. Use this after get_post reports a failed or partial outcome. A failed TikTok channel with no privacy choice is not sent: it stays failed and is listed in skipped, with the fix, while the other failed channels are retried. Returns straight away; call get_post afterwards to read the new per-channel outcome.

## `duplicate_post`

Copy an existing post (content, first comment, channels, media and platform settings such as an Instagram post_type) into a new draft. TikTok settings are never copied: ask the human for the privacy level again. A YouTube publish_at is not copied either. A LinkedIn Page channel in the copy waits for the human's OK in Schedule & Chill before it publishes. Nothing is scheduled or sent — use update_post to set a time, or publish_now to send it. Channels disconnected since the original was written are dropped from the copy.

## `delete_post`

Delete a post in any state. This is a soft delete — the post is recoverable with restore_post, and deleting a scheduled post also stops it from publishing. Deleting a post that already published does NOT remove it from the social platform; it only removes it from Schedule & Chill.

## `restore_post`

Restore a post that was removed by delete_post or cancel_post. A post whose scheduled time has already passed is restored as a draft rather than re-armed, so restoring never publishes anything by itself.

## `get_stats`

Get posting statistics: total, published, scheduled, draft and failed post counts, plus media and connected account totals.

## `get_analytics`

Engagement analytics for published posts over a date window: reach, impressions, likes/comments/shares, video views, engagement rate, per-channel and per-platform breakdowns, and the top posts. Defaults to the last 7 days in the user's own timezone. Use get_stats instead if you only need post counts.

## `browse_media`

Search and browse the media library. Returns media items with ids that can be attached
to posts via schedule_post.

`search` matches the filename, the description (`alt_text`) AND the tags, so a query
like "gym" finds a clip whose description says so even when the filename does not.

`tags` narrows rather than widens: every tag given must be present. Call
list_asset_vocabulary first to see which folders and tags actually exist — inventing a
tag name returns nothing rather than an error.

Results carry `alt_text` and `duration`, which is what lets you tell two clips apart
without downloading them. `total` reports how many matched before the limit was applied.

## `upload_media`

Add a file to the media library. Returns a media_id to pass in media_ids on schedule_post
or update_post. Images and video can be attached to posts; audio is stored for editing
only and can never be attached.

Choose the mode with "source":

- source="url" (the default): pass a public http(s) URL and the filename. The server
```text
  downloads the file itself, makes a thumbnail, reads its dimensions and duration, and
  stores it. The URL must open without a login.
```

- source="local": only for a client that can read files on the person's computer and
```text
  send its own HTTP requests. Pass filename, mime_type and size_bytes (sha256 optional).
  This call uploads nothing: it opens a resumable upload session and returns signed
  links to send the file to, with the chunk size and expiry. The links need no API key
  and no sign-in, so they work the same for a client connected with OAuth or with an
  API key. The finish link answers with the stored file; its `id` is the media_id.
  Steps: https://schedulenchill.com/help/developers/rest-api/media
```

folder, tags and alt_text work in both modes. Set alt_text: it is what browse_media
searches. If the file is only on the person's computer and you cannot read it, ask them
for a public link to it.

## `update_media`

Set the description, tags or folder on a library item. This is how an asset becomes
findable: browse_media searches `alt_text` and tags, so an item with neither is
effectively invisible unless you already know its filename.

Write `alt_text` as the sentence you would want to read in six months — what is in the
shot, who is speaking, what language, whether there is sound. A filename is not a
description.

Only the fields you pass are changed. To clear a field, pass an empty value: `""` for
alt_text or folder, `[]` for tags. Omitting a field leaves it alone.

Call list_asset_vocabulary first and reuse the tags that already exist. Inventing a
near-miss ("gym-video" when the library uses "topic:gym") makes the asset unfindable by
every query that follows the convention.

Changing `alt_text` drops the client approval of every unsent post using the file:
`approvals_reset` counts the posts the client must approve again. An unsent LinkedIn
Page post using the file that is in the owner's OK step (every Page post made by an AI
tool or the API is) waits for the owner's OK again in Schedule & Chill:
`owner_ok_needed` counts those posts. Tell the human to approve them there. A Page post
the owner wrote in the composer and never sent to the OK step is not held by an alt
text change.

## `list_asset_vocabulary`

List the folders and tags actually in use in the media library, with counts.

Call this before browse_media (to filter with terms that exist) and before update_media
(to tag with the convention already in the library rather than a near-miss). A guessed
tag returns an empty result rather than an error, which reads as "there is no such
footage" when the footage is right there under a different name.

## `send_feedback`

Send a message from the person to the team behind Schedule & Chill.

Use it only when the person asks to send feedback, report a problem with Schedule & Chill
or ask for a feature. Send the person's own words, and show them the text before you send
it. Never write feedback on your own. Never put passwords, API keys or other people's data
in it.

---

# Resources

Read-only. No side effects.


## `Connected Accounts`

List of the active connected social media accounts.

## `Upcoming Schedule`

The next 20 upcoming scheduled posts. `content_preview` is truncated to 150 characters — display only, never write it back into update_post.

## `Media Library`

The 20 most recent media files in the library.

## `Get Started`

Copy-pasteable quickstart: discover accounts/groups, upload media, then schedule a post.

---

# Prompts


## `content_idea`

Generate content ideas for social media posts.

## `draft_post`

Help draft a social media post about a given topic.
